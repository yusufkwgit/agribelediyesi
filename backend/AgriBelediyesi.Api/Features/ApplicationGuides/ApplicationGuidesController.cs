using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.ApplicationGuides;

/// <summary>Vatandaş uygulamasının okuduğu, girişsiz uçlar. Taslaklar görünmez.</summary>
[ApiController]
[AllowAnonymous]
[Route("api/application-guides")]
public class ApplicationGuidesController(AppDbContext db) : ControllerBase
{
    /// <summary>Rehber sayısı az olduğundan metinleriyle birlikte döner.</summary>
    [HttpGet]
    public async Task<IReadOnlyList<ApplicationGuideResponse>> List(CancellationToken ct) =>
        await db.ApplicationGuides.Where(g => g.IsPublished).InListOrder()
            .Select(ApplicationGuideMapping.ToResponse).ToListAsync(ct);

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<ApplicationGuideResponse>> Get(Guid id, CancellationToken ct)
    {
        var guide = await db.ApplicationGuides.Where(g => g.Id == id && g.IsPublished)
            .Select(ApplicationGuideMapping.ToResponse).SingleOrDefaultAsync(ct);
        return guide is null ? NotFound() : guide;
    }
}
