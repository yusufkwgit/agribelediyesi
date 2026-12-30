using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Images;
using AgriBelediyesi.Api.Features.Notifications;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.JsonWebTokens;

namespace AgriBelediyesi.Api.Features.Requests;

/// <summary>Vatandaşın girişsiz de kullanabildiği uçlar. Talepleri listeleyen açık bir uç yoktur.</summary>
[ApiController]
[AllowAnonymous]
[Route("api/requests")]
public class RequestsController(
    AppDbContext db, ImageStore images, RequestFiles requestFiles, VideoLinks videoLinks,
    NotificationService notifications, TimeProvider clock) : ControllerBase
{
    public const string CreateRateLimit = "request-create";
    public const string TrackRateLimit = "request-track";
    public const string PhotoRateLimit = "request-photo";

    private string? CitizenId => User.HasClaim(c => c.Type == AppClaims.Citizen)
        ? User.FindFirst(JwtRegisteredClaimNames.Sub)!.Value
        : null;

    /// <summary>Süresi dolmuş token'la gelen istek sessizce girişsiz sayılmasın; istemci yenileyip tekrarlar.</summary>
    private bool IsSessionExpired =>
        Request.Headers.Authorization.Count > 0 && User.Identity is not { IsAuthenticated: true };

    [HttpPost]
    [EnableRateLimiting(CreateRateLimit)]
    [RequestSizeLimit(RequestFiles.MaxBodyBytes)]
    public async Task<ActionResult<TrackedRequest>> Create([FromForm] CreateRequestRequest request)
    {
        if (IsSessionExpired) return SessionExpired();

        var (files, error, statusCode) =
            await requestFiles.SaveAsync(request.Photos ?? [], request.Video, HttpContext.RequestAborted);
        if (error is not null) return Problem(error, statusCode: statusCode);

        var now = clock.GetUtcNow().UtcDateTime;
        var item = new CitizenRequest
        {
            TrackingCode = TrackingCode.Create(),
            CitizenId = CitizenId,
            Category = request.Category!.Value,
            Description = request.Description.Trim(),
            Neighborhood = request.Neighborhood.Trim(),
            LocationNote = Clean(request.LocationNote),
            FullName = Clean(request.FullName),
            Phone = request.Phone.Trim(),
            Files = files,
            Status = RequestStatus.Alindi,
            CreatedAt = now,
            UpdatedAt = now,
        };
        db.Requests.Add(item);
        notifications.AddRequestCreated(item);
        try
        {
            await db.SaveChangesAsync();
        }
        catch
        {
            requestFiles.Delete(files);
            throw;
        }

        return CreatedAtAction(nameof(Track), new { code = item.TrackingCode }, TrackedRequest.From(item, CitizenId));
    }

    [HttpGet("{code}")]
    [EnableRateLimiting(TrackRateLimit)]
    public async Task<ActionResult<TrackedRequest>> Track(string code, CancellationToken ct)
    {
        if (IsSessionExpired) return SessionExpired();
        Response.Headers.CacheControl = "no-store";
        return await FindAsync(code, ct) is { } item ? TrackedRequest.From(item, CitizenId) : NotFoundByCode();
    }

    /// <summary>Hangi fotoğrafın kime açık olduğu: <see cref="TrackedRequest.IsVisible"/>.</summary>
    [HttpGet("{code}/photos/{photoId:guid}")]
    [EnableRateLimiting(PhotoRateLimit)]
    public async Task<IActionResult> Photo(string code, Guid photoId, CancellationToken ct)
    {
        if (IsSessionExpired) return SessionExpired();
        Response.Headers.CacheControl = "no-store";
        var item = await FindAsync(code, ct);
        var photo = item?.Files.Find(f => f.Id == photoId && TrackedRequest.IsVisible(item, f, CitizenId));
        return photo is not null && images.OpenPrivate(photo.FileName) is { } stream
            ? File(stream, "image/jpeg")
            : NotFound();
    }

    /// <summary>Çözülen talebe bir kez puan verir; puan sonradan değiştirilemez.</summary>
    [HttpPost("{code}/rating")]
    [EnableRateLimiting(TrackRateLimit)]
    public async Task<ActionResult<TrackedRequest>> Rate(string code, RateRequestRequest request)
    {
        if (IsSessionExpired) return SessionExpired();
        Response.Headers.CacheControl = "no-store";
        if (await FindAsync(code, HttpContext.RequestAborted) is not { } item) return NotFoundByCode();
        if (!TrackedRequest.MayRate(item, CitizenId))
        {
            return Problem("Bu talebi yalnızca gönderen hesap değerlendirebilir.",
                statusCode: StatusCodes.Status403Forbidden);
        }

        // Koşul sorgudadır: aynı anda gelen iki istekten yalnızca biri yazılır.
        var updated = await db.Requests
            .Where(r => r.Id == item.Id && r.Status == RequestStatus.Cozuldu && r.Rating == null)
            .ExecuteUpdateAsync(set => set.SetProperty(r => r.Rating, request.Rating));
        if (updated == 0)
        {
            return Problem("Yalnızca çözülen talepler, bir kez değerlendirilebilir.",
                statusCode: StatusCodes.Status409Conflict);
        }

        item.Rating = request.Rating;
        return TrackedRequest.From(item, CitizenId);
    }

    /// <summary>Bağlantıyı yalnızca panel verir; bkz. <see cref="VideoLinks"/>.</summary>
    [HttpGet("video/{token}")]
    public IActionResult Video(string token)
    {
        Response.Headers.CacheControl = "private, no-store";
        Response.Headers.XContentTypeOptions = "nosniff";
        return videoLinks.Read(token) is { } name && images.OpenPrivate(name) is { } stream
            ? File(stream, ImageStore.VideoContentTypeOf(name), enableRangeProcessing: true)
            : Problem("Bağlantının süresi dolmuş. Talebi panelde yeniden açın.",
                statusCode: StatusCodes.Status404NotFound);
    }

    private async Task<CitizenRequest?> FindAsync(string code, CancellationToken ct) =>
        TrackingCode.Normalize(code) is { } normalized
            ? await db.Requests.AsNoTracking().Include(r => r.Files)
                .SingleOrDefaultAsync(r => r.TrackingCode == normalized, ct)
            : null;

    private ObjectResult NotFoundByCode() =>
        Problem("Bu koda ait talep bulunamadı.", statusCode: StatusCodes.Status404NotFound);

    private ObjectResult SessionExpired() => Problem("Oturumunuz sona erdi. Lütfen yeniden giriş yapın.",
        statusCode: StatusCodes.Status401Unauthorized);

    private static string? Clean(string? value) => string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}
