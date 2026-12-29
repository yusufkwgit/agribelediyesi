using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Images;
using AgriBelediyesi.Api.Features.Notifications;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Requests;

[ApiController]
[Authorize(AppPolicies.ManageRequests)]
[Route("api/admin/requests")]
public class AdminRequestsController(
    AppDbContext db, ImageStore images, VideoLinks videoLinks, AuditLogger audit,
    NotificationService notifications, TimeProvider clock)
    : ControllerBase
{
    private const int PageSize = 50;

    /// <summary>En yeni talep önce; <paramref name="skip"/> kadar kayıt atlanıp bir sayfa döner.</summary>
    [HttpGet]
    public async Task<AdminRequestPage> List(
        RequestStatus? status, RequestCategory? category, string? search, CancellationToken ct, int skip = 0,
        bool overdue = false)
    {
        var query = db.Requests.AsNoTracking();
        if (status is not null) query = query.Where(r => r.Status == status);
        if (overdue) query = query.Where(CitizenRequest.IsOverdue(clock.GetUtcNow().UtcDateTime));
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
                r.Status, r.Files.Any(f => f.Kind == RequestFileKind.Photo),
                r.Files.Any(f => f.Kind == RequestFileKind.Video), r.CreatedAt))
            .ToListAsync(ct);
        return new AdminRequestPage(items, await query.CountAsync(ct));
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<AdminRequest>> Get(Guid id, CancellationToken ct)
    {
        var item = await db.Requests.AsNoTracking().Include(r => r.Files).SingleOrDefaultAsync(r => r.Id == id, ct);
        if (item is null) return NotFound();
        await audit.SaveViewAsync(item);
        return ToResponse(item);
    }

    [HttpGet("{id:guid}/photos/{photoId:guid}")]
    public async Task<IActionResult> Photo(Guid id, Guid photoId, CancellationToken ct)
    {
        var item = await db.Requests.AsNoTracking().Include(r => r.Files).SingleOrDefaultAsync(r => r.Id == id, ct);
        var photo = item?.Files.Find(f => f.Id == photoId && f.Kind == RequestFileKind.Photo);
        if (item is null || photo is null) return NotFound();
        await audit.SaveViewAsync(item);
        var stream = images.OpenPrivate(photo.FileName);
        if (stream is null) return NotFound();
        Response.Headers.CacheControl = "no-store";
        return File(stream, "image/jpeg");
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<AdminRequest>> Update(Guid id, UpdateRequestRequest request)
    {
        var item = await db.Requests.Include(r => r.Files).SingleOrDefaultAsync(r => r.Id == id);
        if (item is null) return NotFound();
        var (oldStatus, oldReply) = (item.Status, item.Reply);
        item.Status = request.Status!.Value;
        item.Reply = string.IsNullOrWhiteSpace(request.Reply) ? null : request.Reply.Trim();
        item.UpdatedAt = clock.GetUtcNow().UtcDateTime;
        var changes = new List<string>();
        if (item.Status != oldStatus) changes.Add($"Durum: {LabelOf(oldStatus)} → {LabelOf(item.Status)}");
        // Yanıtın metni kişisel bilgi içerebilir; yazılmaz.
        if (item.Reply != oldReply) changes.Add(item.Reply is null ? "Yanıt kaldırıldı" : "Yanıt yazıldı");
        audit.Add(AuditAction.Updated, AuditModule.Requests, item.Id, item.TrackingCode,
            changes.Count == 0 ? null : string.Join("; ", changes));
        notifications.AddRequestUpdated(item, oldStatus, oldReply);
        await db.SaveChangesAsync();
        return ToResponse(item);
    }

    private static string LabelOf(RequestStatus status) => status switch
    {
        RequestStatus.Alindi => "Alındı",
        RequestStatus.Inceleniyor => "İnceleniyor",
        RequestStatus.Cozuldu => "Çözüldü",
        RequestStatus.Reddedildi => "Reddedildi",
        _ => status.ToString(),
    };

    private AdminRequest ToResponse(CitizenRequest r) => new(
        r.Id, r.TrackingCode, r.Category, r.Description, r.Neighborhood, r.LocationNote, r.FullName, r.Phone,
        [.. r.Files.Where(f => f.Kind == RequestFileKind.Photo).OrderBy(f => f.SortOrder).Select(f => f.Id)],
        r.Files.Find(f => f.Kind == RequestFileKind.Video) is { } video ? videoLinks.Create(video.FileName) : null,
        r.Status, r.Reply, r.CreatedAt, r.UpdatedAt);
}
