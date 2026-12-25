using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.News;

/// <summary>Vatandaş uygulamasının okuduğu, girişsiz uçlar.</summary>
[ApiController]
[AllowAnonymous]
[Route("api/news")]
public class NewsController(AppDbContext db) : ControllerBase
{
    [HttpGet]
    public async Task<IReadOnlyList<NewsListItem>> List(
        [Range(1, 100)] int limit = 100, CancellationToken ct = default) =>
        await db.News
            .Where(n => n.IsPublished)
            .OrderByDescending(n => n.PublishedAt)
            .Take(limit)
            .Select(n => new NewsListItem(n.Id, n.Title, n.Summary, n.Category, n.ImageUrl, n.PublishedAt!.Value))
            .ToListAsync(ct);

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<NewsDetail>> Get(Guid id, CancellationToken ct)
    {
        var item = await db.News
            .Where(n => n.Id == id && n.IsPublished)
            .Select(n => new NewsDetail(
                n.Id, n.Title, n.Summary, n.Content, n.Category, n.ImageUrl, n.PublishedAt!.Value))
            .SingleOrDefaultAsync(ct);
        return item is null ? NotFound() : item;
    }
}
