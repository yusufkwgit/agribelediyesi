using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Images;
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
public class RequestsController(AppDbContext db, ImageStore images, TimeProvider clock) : ControllerBase
{
    public const string CreateRateLimit = "request-create";
    public const string TrackRateLimit = "request-track";

    // Fotoğraf base64 olarak üçte bir büyür.
    private const int MaxBodyBytes = ImageStore.MaxUploadBytes / 3 * 4 + 64 * 1024;

    [HttpPost]
    [EnableRateLimiting(CreateRateLimit)]
    [RequestSizeLimit(MaxBodyBytes)]
    public async Task<ActionResult<TrackedRequest>> Create(CreateRequestRequest request)
    {
        // Süresi dolmuş token'la gelen talep sessizce hesapsız kaydedilmesin; istemci yenileyip tekrarlar.
        if (Request.Headers.Authorization.Count > 0 && User.Identity is not { IsAuthenticated: true })
        {
            return Problem("Oturumunuz sona erdi. Lütfen yeniden giriş yapın.",
                statusCode: StatusCodes.Status401Unauthorized);
        }

        string? photo = null;
        if (request.Photo is { Length: > 0 } bytes)
        {
            if (bytes.Length > ImageStore.MaxUploadBytes)
            {
                return Problem("Fotoğraf en fazla 10 MB olabilir.",
                    statusCode: StatusCodes.Status413PayloadTooLarge);
            }

            photo = await images.SavePrivateAsync(bytes);
            if (photo is null)
            {
                return Problem("Fotoğraf okunamadı. JPEG, PNG veya WebP görsel seçin.",
                    statusCode: StatusCodes.Status400BadRequest);
            }
        }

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
            PhotoFile = photo,
            Status = RequestStatus.Alindi,
            CreatedAt = now,
            UpdatedAt = now,
        };
        db.Requests.Add(item);
        try
        {
            await db.SaveChangesAsync();
        }
        catch
        {
            // Kaydı olmayan kişisel fotoğraf diskte kalmasın.
            if (photo is not null) images.DeletePrivate(photo);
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

    private static string? Clean(string? value) => string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}
