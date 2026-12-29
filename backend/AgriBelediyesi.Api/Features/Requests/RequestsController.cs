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

    [HttpPost]
    [EnableRateLimiting(CreateRateLimit)]
    [RequestSizeLimit(RequestFiles.MaxBodyBytes)]
    public async Task<ActionResult<TrackedRequest>> Create([FromForm] CreateRequestRequest request)
    {
        // Süresi dolmuş token'la gelen talep sessizce hesapsız kaydedilmesin; istemci yenileyip tekrarlar.
        if (Request.Headers.Authorization.Count > 0 && User.Identity is not { IsAuthenticated: true })
        {
            return Problem("Oturumunuz sona erdi. Lütfen yeniden giriş yapın.",
                statusCode: StatusCodes.Status401Unauthorized);
        }

        var (files, error, statusCode) =
            await requestFiles.SaveAsync(request.Photos ?? [], request.Video, HttpContext.RequestAborted);
        if (error is not null) return Problem(error, statusCode: statusCode);

        var now = clock.GetUtcNow().UtcDateTime;
        var item = new CitizenRequest
        {
            TrackingCode = TrackingCode.Create(),
            CitizenId = User.HasClaim(c => c.Type == AppClaims.Citizen)
                ? User.FindFirst(JwtRegisteredClaimNames.Sub)!.Value
                : null,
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

        return CreatedAtAction(nameof(Track), new { code = item.TrackingCode }, TrackedRequest.From(item));
    }

    [HttpGet("{code}")]
    [EnableRateLimiting(TrackRateLimit)]
    public async Task<ActionResult<TrackedRequest>> Track(string code, CancellationToken ct)
    {
        Response.Headers.CacheControl = "no-store";
        var normalized = TrackingCode.Normalize(code);
        var item = normalized is null
            ? null
            : await db.Requests.AsNoTracking().SingleOrDefaultAsync(r => r.TrackingCode == normalized, ct);
        return item is null
            ? Problem("Bu koda ait talep bulunamadı.", statusCode: StatusCodes.Status404NotFound)
            : TrackedRequest.From(item);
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

    private static string? Clean(string? value) => string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}
