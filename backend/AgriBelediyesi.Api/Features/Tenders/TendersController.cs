using System.ComponentModel.DataAnnotations;
using System.Linq.Expressions;
using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Tenders;

/// <summary>Vatandaş uygulamasının okuduğu, girişsiz uçlar.</summary>
[ApiController]
[AllowAnonymous]
[Route("api/tenders")]
public class TendersController(AppDbContext db) : ControllerBase
{
    private static readonly Expression<Func<Tender, TenderResponse>> ToResponse = t => new TenderResponse(
        t.Id, t.Title, t.Summary, t.Number, t.TenderAt, t.OfficialUrl, t.PublishedAt!.Value);

    [HttpGet]
    public async Task<IReadOnlyList<TenderResponse>> List(
        [Range(1, 100)] int limit = 100, CancellationToken ct = default) =>
        await db.Tenders
            .Where(t => t.IsPublished)
            .OrderByDescending(t => t.PublishedAt)
            .Take(limit)
            .Select(ToResponse)
            .ToListAsync(ct);

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<TenderResponse>> Get(Guid id, CancellationToken ct)
    {
        var item = await db.Tenders
            .Where(t => t.Id == id && t.IsPublished)
            .Select(ToResponse)
            .SingleOrDefaultAsync(ct);
        return item is null ? NotFound() : item;
    }
}
