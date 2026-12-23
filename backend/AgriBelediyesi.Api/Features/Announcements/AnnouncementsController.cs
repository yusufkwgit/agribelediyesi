using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Announcements;

/// <summary>Vatandaş uygulamasının okuduğu, girişsiz uçlar.</summary>
[ApiController]
[AllowAnonymous]
[Route("api/announcements")]
public class AnnouncementsController(AppDbContext db) : ControllerBase
{
    [HttpGet]
    public async Task<IReadOnlyList<AnnouncementListItem>> List(
        [Range(1, 100)] int limit = 100, CancellationToken ct = default) =>
        await db.Announcements
            .Where(a => a.IsPublished)
            .OrderByDescending(a => a.PublishedAt)
            .Take(limit)
            .Select(a => new AnnouncementListItem(a.Id, a.Title, a.Summary, a.Category, a.PublishedAt!.Value))
            .ToListAsync(ct);

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<AnnouncementDetail>> Get(Guid id, CancellationToken ct)
    {
        var item = await db.Announcements
            .Where(a => a.Id == id && a.IsPublished)
            .Select(a => new AnnouncementDetail(
                a.Id, a.Title, a.Summary, a.Content, a.Category, a.PublishedAt!.Value))
            .SingleOrDefaultAsync(ct);
        return item is null ? NotFound() : item;
    }
}
