using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Events;

/// <summary>Vatandaş uygulamasının okuduğu, girişsiz uçlar.</summary>
[ApiController]
[AllowAnonymous]
[Route("api/events")]
public class EventsController(AppDbContext db, TimeProvider clock) : ControllerBase
{
    /// <summary>Süren ve yaklaşan etkinlikler, yakından uzağa.</summary>
    [HttpGet]
    public async Task<IReadOnlyList<EventListItem>> List(
        [Range(1, 100)] int limit = 100, CancellationToken ct = default)
    {
        var now = clock.GetUtcNow().UtcDateTime;
        return await db.Events
            .Where(e => e.IsPublished && e.VisibleUntil > now)
            .OrderBy(e => e.StartsAt)
            .Take(limit)
            .Select(e => new EventListItem(e.Id, e.Title, e.Category, e.Venue, e.ImageUrl, e.StartsAt, e.EndsAt))
            .ToListAsync(ct);
    }

    /// <summary>Geçmiş etkinlikleri de döndürür; eski bağlantılar çalışmaya devam eder.</summary>
    [HttpGet("{id:guid}")]
    public async Task<ActionResult<EventDetail>> Get(Guid id, CancellationToken ct)
    {
        var item = await db.Events
            .Where(e => e.Id == id && e.IsPublished)
            .Select(e => new EventDetail(
                e.Id, e.Title, e.Content, e.Category, e.Venue, e.ImageUrl, e.StartsAt, e.EndsAt))
            .SingleOrDefaultAsync(ct);
        return item is null ? NotFound() : item;
    }
}
