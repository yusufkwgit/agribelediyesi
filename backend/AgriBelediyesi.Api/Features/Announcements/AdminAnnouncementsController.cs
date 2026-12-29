using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Notifications;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Announcements;

/// <summary>Yönetim panelinin uçları; taslakları da döndürür.</summary>
[ApiController]
[Authorize(AppPolicies.ManageContent)]
[Route("api/admin/announcements")]
public class AdminAnnouncementsController(
    AppDbContext db, AuditLogger audit, NotificationService notifications, TimeProvider clock)
    : ControllerBase
{
    [HttpGet]
    public async Task<IReadOnlyList<AdminAnnouncementListItem>> List(CancellationToken ct) =>
        await db.Announcements
            .OrderByDescending(a => a.PublishedAt ?? a.CreatedAt)
            .Select(a => new AdminAnnouncementListItem(
                a.Id, a.Title, a.Summary, a.Category, a.IsPublished, a.PublishedAt, a.UpdatedAt))
            .ToListAsync(ct);

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<AdminAnnouncementDetail>> Get(Guid id, CancellationToken ct)
    {
        var item = await db.Announcements.AsNoTracking().SingleOrDefaultAsync(a => a.Id == id, ct);
        return item is null ? NotFound() : ToDetail(item);
    }

    [HttpPost]
    public async Task<ActionResult<AdminAnnouncementDetail>> Create(SaveAnnouncementRequest request)
    {
        var item = new Announcement
        {
            Title = "",
            Summary = "",
            CreatedAt = clock.GetUtcNow().UtcDateTime,
        };
        Apply(item, request);
        db.Announcements.Add(item);
        audit.AddCreated(AuditModule.Announcements, item.Id, item.Title, item.IsPublished);
        notifications.AddIfFirstPublished(item, null);
        await db.SaveChangesAsync();
        return CreatedAtAction(nameof(Get), new { id = item.Id }, ToDetail(item));
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<AdminAnnouncementDetail>> Update(Guid id, SaveAnnouncementRequest request)
    {
        var item = await db.Announcements.FindAsync(id);
        if (item is null) return NotFound();
        var (wasPublished, firstPublishedAt) = (item.IsPublished, item.PublishedAt);
        Apply(item, request);
        audit.AddUpdated(AuditModule.Announcements, item.Id, item.Title, wasPublished, item.IsPublished);
        notifications.AddIfFirstPublished(item, firstPublishedAt);
        await db.SaveChangesAsync();
        return ToDetail(item);
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        var item = await db.Announcements.FindAsync(id);
        if (item is null) return NotFound();
        db.Announcements.Remove(item);
        audit.Add(AuditAction.Deleted, AuditModule.Announcements, item.Id, item.Title);
        await db.SaveChangesAsync();
        return NoContent();
    }

    private void Apply(Announcement item, SaveAnnouncementRequest request)
    {
        var now = clock.GetUtcNow().UtcDateTime;
        item.Title = request.Title.Trim();
        item.Summary = request.Summary.Trim();
        item.Content = request.Content?.Trim() ?? "";
        item.Category = request.Category!.Value;
        item.IsPublished = request.IsPublished;
        if (item.IsPublished) item.PublishedAt ??= now;
        item.UpdatedAt = now;
    }

    private static AdminAnnouncementDetail ToDetail(Announcement a) => new(
        a.Id, a.Title, a.Summary, a.Content, a.Category, a.IsPublished, a.PublishedAt, a.UpdatedAt);
}
