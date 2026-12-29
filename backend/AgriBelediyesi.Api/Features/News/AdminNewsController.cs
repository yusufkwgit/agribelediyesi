using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Images;
using AgriBelediyesi.Api.Features.Notifications;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.News;

/// <summary>Yönetim panelinin uçları; taslakları da döndürür.</summary>
[ApiController]
[Authorize(AppPolicies.ManageContent)]
[Route("api/admin/news")]
public class AdminNewsController(
    AppDbContext db, ContentImages images, AuditLogger audit, NotificationService notifications, TimeProvider clock)
    : ControllerBase
{
    [HttpGet]
    public async Task<IReadOnlyList<AdminNewsListItem>> List(CancellationToken ct) =>
        await db.News
            .OrderByDescending(n => n.PublishedAt ?? n.CreatedAt)
            .Select(n => new AdminNewsListItem(
                n.Id, n.Title, n.Summary, n.Category, n.ImageUrl, n.IsPublished, n.PublishedAt, n.UpdatedAt))
            .ToListAsync(ct);

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<AdminNewsDetail>> Get(Guid id, CancellationToken ct)
    {
        var item = await db.News.AsNoTracking().SingleOrDefaultAsync(n => n.Id == id, ct);
        return item is null ? NotFound() : ToDetail(item);
    }

    [HttpPost]
    public async Task<ActionResult<AdminNewsDetail>> Create(SaveNewsRequest request)
    {
        if (!images.Validate(request.ImageUrl, ModelState)) return ValidationProblem(ModelState);
        var item = new NewsArticle
        {
            Title = "",
            Summary = "",
            CreatedAt = clock.GetUtcNow().UtcDateTime,
        };
        Apply(item, request);
        db.News.Add(item);
        audit.AddCreated(AuditModule.News, item.Id, item.Title, item.IsPublished);
        notifications.AddIfFirstPublished(item, null);
        await db.SaveChangesAsync();
        return CreatedAtAction(nameof(Get), new { id = item.Id }, ToDetail(item));
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<AdminNewsDetail>> Update(Guid id, SaveNewsRequest request)
    {
        var item = await db.News.FindAsync(id);
        if (item is null) return NotFound();
        if (!images.Validate(request.ImageUrl, ModelState)) return ValidationProblem(ModelState);
        var oldImage = item.ImageUrl;
        var (wasPublished, firstPublishedAt) = (item.IsPublished, item.PublishedAt);
        Apply(item, request);
        audit.AddUpdated(AuditModule.News, item.Id, item.Title, wasPublished, item.IsPublished);
        notifications.AddIfFirstPublished(item, firstPublishedAt);
        await db.SaveChangesAsync();
        await images.DeleteIfUnusedAsync(oldImage);
        return ToDetail(item);
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        var item = await db.News.FindAsync(id);
        if (item is null) return NotFound();
        db.News.Remove(item);
        audit.Add(AuditAction.Deleted, AuditModule.News, item.Id, item.Title);
        await db.SaveChangesAsync();
        await images.DeleteIfUnusedAsync(item.ImageUrl);
        return NoContent();
    }

    private void Apply(NewsArticle item, SaveNewsRequest request)
    {
        var now = clock.GetUtcNow().UtcDateTime;
        item.Title = request.Title.Trim();
        item.Summary = request.Summary.Trim();
        item.Content = request.Content?.Trim() ?? "";
        item.Category = request.Category!.Value;
        item.ImageUrl = request.ImageUrl;
        item.IsPublished = request.IsPublished;
        if (item.IsPublished) item.PublishedAt ??= now;
        item.UpdatedAt = now;
    }

    private static AdminNewsDetail ToDetail(NewsArticle n) => new(
        n.Id, n.Title, n.Summary, n.Content, n.Category, n.ImageUrl, n.IsPublished, n.PublishedAt, n.UpdatedAt);
}
