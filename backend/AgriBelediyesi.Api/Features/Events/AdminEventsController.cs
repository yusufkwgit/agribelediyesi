using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Images;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Events;

/// <summary>Yönetim panelinin uçları; taslak ve geçmiş etkinlikleri de döndürür.</summary>
[ApiController]
[Authorize(AppPolicies.ManageContent)]
[Route("api/admin/events")]
public class AdminEventsController(AppDbContext db, ContentImages images, AuditLogger audit, TimeProvider clock) : ControllerBase
{
    private DateTime Now => clock.GetUtcNow().UtcDateTime;

    [HttpGet]
    public async Task<IReadOnlyList<AdminEventListItem>> List(CancellationToken ct)
    {
        var now = Now;
        return await db.Events
            .OrderByDescending(e => e.StartsAt)
            .Select(e => new AdminEventListItem(
                e.Id, e.Title, e.Category, e.Venue, e.ImageUrl, e.StartsAt, e.EndsAt,
                e.VisibleUntil <= now, e.IsPublished, e.UpdatedAt))
            .ToListAsync(ct);
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<AdminEventDetail>> Get(Guid id, CancellationToken ct)
    {
        var item = await db.Events.AsNoTracking().SingleOrDefaultAsync(e => e.Id == id, ct);
        return item is null ? NotFound() : ToDetail(item);
    }

    [HttpPost]
    public async Task<ActionResult<AdminEventDetail>> Create(SaveEventRequest request)
    {
        if (!images.Validate(request.ImageUrl, ModelState)) return ValidationProblem(ModelState);
        var item = new Event { Title = "", Venue = "", CreatedAt = Now };
        Apply(item, request);
        db.Events.Add(item);
        audit.AddCreated(AuditModule.Events, item.Id, item.Title, item.IsPublished);
        await db.SaveChangesAsync();
        return CreatedAtAction(nameof(Get), new { id = item.Id }, ToDetail(item));
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<AdminEventDetail>> Update(Guid id, SaveEventRequest request)
    {
        var item = await db.Events.FindAsync(id);
        if (item is null) return NotFound();
        if (!images.Validate(request.ImageUrl, ModelState)) return ValidationProblem(ModelState);
        var oldImage = item.ImageUrl;
        var wasPublished = item.IsPublished;
        Apply(item, request);
        audit.AddUpdated(AuditModule.Events, item.Id, item.Title, wasPublished, item.IsPublished);
        await db.SaveChangesAsync();
        await images.DeleteIfUnusedAsync(oldImage);
        return ToDetail(item);
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        var item = await db.Events.FindAsync(id);
        if (item is null) return NotFound();
        db.Events.Remove(item);
        audit.Add(AuditAction.Deleted, AuditModule.Events, item.Id, item.Title);
        await db.SaveChangesAsync();
        await images.DeleteIfUnusedAsync(item.ImageUrl);
        return NoContent();
    }

    private void Apply(Event item, SaveEventRequest request)
    {
        item.Title = request.Title.Trim();
        item.Content = request.Content?.Trim() ?? "";
        item.Category = request.Category!.Value;
        item.Venue = request.Venue.Trim();
        item.ImageUrl = request.ImageUrl;
        item.Schedule(request.StartsAt!.Value.UtcDateTime, request.EndsAt?.UtcDateTime);
        item.IsPublished = request.IsPublished;
        item.UpdatedAt = Now;
    }

    private AdminEventDetail ToDetail(Event e) => new(
        e.Id, e.Title, e.Content, e.Category, e.Venue, e.ImageUrl, e.StartsAt, e.EndsAt,
        e.VisibleUntil <= Now, e.IsPublished, e.UpdatedAt);
}
