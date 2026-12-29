using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.ApplicationGuides;

/// <summary>Yönetim panelinin uçları; taslakları da döndürür.</summary>
[ApiController]
[Authorize(AppPolicies.ManageContent)]
[Route("api/admin/application-guides")]
public class AdminApplicationGuidesController(AppDbContext db, AuditLogger audit, TimeProvider clock) : ControllerBase
{
    [HttpGet]
    public async Task<IReadOnlyList<AdminApplicationGuide>> List(CancellationToken ct) =>
        await db.ApplicationGuides.InListOrder().Select(ApplicationGuideMapping.ToAdmin).ToListAsync(ct);

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<AdminApplicationGuide>> Get(Guid id, CancellationToken ct = default)
    {
        var guide = await db.ApplicationGuides.Where(g => g.Id == id)
            .Select(ApplicationGuideMapping.ToAdmin).SingleOrDefaultAsync(ct);
        return guide is null ? NotFound() : guide;
    }

    [HttpPost]
    public async Task<ActionResult<AdminApplicationGuide>> Create(SaveApplicationGuideRequest request)
    {
        var guide = new ApplicationGuide { Title = "" };
        Apply(guide, request);
        db.ApplicationGuides.Add(guide);
        audit.AddCreated(AuditModule.ApplicationGuides, guide.Id, guide.Title, guide.IsPublished);
        await db.SaveChangesAsync();
        return CreatedAtAction(nameof(Get), new { id = guide.Id }, (await Get(guide.Id)).Value);
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<AdminApplicationGuide>> Update(Guid id, SaveApplicationGuideRequest request)
    {
        var guide = await db.ApplicationGuides.Include(g => g.Sections).SingleOrDefaultAsync(g => g.Id == id);
        if (guide is null) return NotFound();
        var wasPublished = guide.IsPublished;
        Apply(guide, request);
        audit.AddUpdated(AuditModule.ApplicationGuides, guide.Id, guide.Title, wasPublished, guide.IsPublished);
        await db.SaveChangesAsync();
        return await Get(id);
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        var guide = await db.ApplicationGuides.FindAsync(id);
        if (guide is null) return NotFound();
        db.ApplicationGuides.Remove(guide);
        audit.Add(AuditAction.Deleted, AuditModule.ApplicationGuides, guide.Id, guide.Title);
        await db.SaveChangesAsync();
        return NoContent();
    }

    private void Apply(ApplicationGuide guide, SaveApplicationGuideRequest request)
    {
        guide.Title = request.Title.Trim();
        guide.Summary = Optional(request.Summary);
        guide.Phone = Optional(request.Phone);
        guide.OnlineUrl = Optional(request.OnlineUrl);
        guide.SortOrder = request.SortOrder;
        guide.IsPublished = request.IsPublished;
        guide.UpdatedAt = clock.GetUtcNow().UtcDateTime;

        guide.Sections.Clear();
        guide.Sections.AddRange(request.Sections.Select((section, index) => new ApplicationGuideSection
        {
            Order = index + 1, Title = section.Title.Trim(), Body = section.Body.Trim(),
        }));
    }

    private static string? Optional(string? value) => string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}
