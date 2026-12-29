using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Notifications;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Tenders;

/// <summary>Yönetim panelinin uçları; taslakları da döndürür.</summary>
[ApiController]
[Authorize(AppPolicies.ManageContent)]
[Route("api/admin/tenders")]
public class AdminTendersController(
    AppDbContext db, AuditLogger audit, NotificationService notifications, TimeProvider clock)
    : ControllerBase
{
    [HttpGet]
    public async Task<IReadOnlyList<AdminTender>> List(CancellationToken ct)
    {
        var items = await db.Tenders.AsNoTracking()
            .OrderByDescending(t => t.PublishedAt ?? t.CreatedAt)
            .ToListAsync(ct);
        return items.Select(ToResponse).ToList();
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<AdminTender>> Get(Guid id, CancellationToken ct)
    {
        var item = await db.Tenders.AsNoTracking().SingleOrDefaultAsync(t => t.Id == id, ct);
        return item is null ? NotFound() : ToResponse(item);
    }

    [HttpPost]
    public async Task<ActionResult<AdminTender>> Create(SaveTenderRequest request)
    {
        var item = new Tender { Title = "", OfficialUrl = "", CreatedAt = clock.GetUtcNow().UtcDateTime };
        Apply(item, request);
        db.Tenders.Add(item);
        audit.AddCreated(AuditModule.Tenders, item.Id, item.Title, item.IsPublished);
        notifications.AddIfFirstPublished(item, null);
        await db.SaveChangesAsync();
        return CreatedAtAction(nameof(Get), new { id = item.Id }, ToResponse(item));
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<AdminTender>> Update(Guid id, SaveTenderRequest request)
    {
        var item = await db.Tenders.FindAsync(id);
        if (item is null) return NotFound();
        var (wasPublished, firstPublishedAt) = (item.IsPublished, item.PublishedAt);
        Apply(item, request);
        audit.AddUpdated(AuditModule.Tenders, item.Id, item.Title, wasPublished, item.IsPublished);
        notifications.AddIfFirstPublished(item, firstPublishedAt);
        await db.SaveChangesAsync();
        return ToResponse(item);
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        var item = await db.Tenders.FindAsync(id);
        if (item is null) return NotFound();
        db.Tenders.Remove(item);
        audit.Add(AuditAction.Deleted, AuditModule.Tenders, item.Id, item.Title);
        await db.SaveChangesAsync();
        return NoContent();
    }

    private void Apply(Tender item, SaveTenderRequest request)
    {
        var now = clock.GetUtcNow().UtcDateTime;
        item.Title = request.Title.Trim();
        item.Summary = Optional(request.Summary);
        item.Number = Optional(request.Number);
        item.TenderAt = request.TenderAt?.UtcDateTime;
        item.OfficialUrl = request.OfficialUrl.Trim();
        item.IsPublished = request.IsPublished;
        if (item.IsPublished) item.PublishedAt ??= now;
        item.UpdatedAt = now;
    }

    private static string? Optional(string? value) => string.IsNullOrWhiteSpace(value) ? null : value.Trim();

    private static AdminTender ToResponse(Tender t) => new(
        t.Id, t.Title, t.Summary, t.Number, t.TenderAt, t.OfficialUrl, t.IsPublished, t.PublishedAt, t.UpdatedAt);
}
