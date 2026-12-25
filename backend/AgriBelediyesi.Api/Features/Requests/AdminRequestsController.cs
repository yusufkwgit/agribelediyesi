using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Images;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Requests;

[ApiController]
[Authorize(AppPolicies.ManageRequests)]
[Route("api/admin/requests")]
public class AdminRequestsController(AppDbContext db, ImageStore images, TimeProvider clock) : ControllerBase
{
    private const int PageSize = 50;

    /// <summary>En yeni talep önce; <paramref name="skip"/> kadar kayıt atlanıp bir sayfa döner.</summary>
    [HttpGet]
    public async Task<AdminRequestPage> List(
        RequestStatus? status, RequestCategory? category, string? search, CancellationToken ct, int skip = 0)
    {
        var query = db.Requests.AsNoTracking();
        if (status is not null) query = query.Where(r => r.Status == status);
        if (category is not null) query = query.Where(r => r.Category == category);
        if (!string.IsNullOrWhiteSpace(search))
        {
            var text = search.Trim();
            query = query.Where(r => r.TrackingCode.Contains(text) || r.Description.Contains(text) ||
                r.Neighborhood.Contains(text) || r.FullName!.Contains(text) || r.Phone.Contains(text));
        }

        var items = await query
            .OrderByDescending(r => r.CreatedAt).ThenBy(r => r.Id)
            .Skip(Math.Max(0, skip)).Take(PageSize)
            .Select(r => new AdminRequestSummary(r.Id, r.TrackingCode, r.Category, r.Description, r.Neighborhood,
                r.Status, r.PhotoFile != null, r.CreatedAt))
            .ToListAsync(ct);
        return new AdminRequestPage(items, await query.CountAsync(ct));
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<AdminRequest>> Get(Guid id, CancellationToken ct)
    {
        var item = await db.Requests.AsNoTracking().SingleOrDefaultAsync(r => r.Id == id, ct);
        return item is null ? NotFound() : ToResponse(item);
    }

    [HttpGet("{id:guid}/photo")]
    public async Task<IActionResult> Photo(Guid id, CancellationToken ct)
    {
        var file = await db.Requests.Where(r => r.Id == id).Select(r => r.PhotoFile).SingleOrDefaultAsync(ct);
        var stream = file is null ? null : images.OpenPrivate(file);
        if (stream is null) return NotFound();
        Response.Headers.CacheControl = "no-store";
        return File(stream, "image/jpeg");
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<AdminRequest>> Update(Guid id, UpdateRequestRequest request)
    {
        var item = await db.Requests.FindAsync(id);
        if (item is null) return NotFound();
        item.Status = request.Status!.Value;
        item.Reply = string.IsNullOrWhiteSpace(request.Reply) ? null : request.Reply.Trim();
        item.UpdatedAt = clock.GetUtcNow().UtcDateTime;
        await db.SaveChangesAsync();
        return ToResponse(item);
    }

    private static AdminRequest ToResponse(CitizenRequest r) => new(
        r.Id, r.TrackingCode, r.Category, r.Description, r.Neighborhood, r.LocationNote, r.FullName, r.Phone,
        r.PhotoFile is not null, r.Status, r.Reply, r.CreatedAt, r.UpdatedAt);
}
