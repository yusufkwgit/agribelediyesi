using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Obituaries;

/// <summary>Yönetim panelinin uçları; taslak ve süresi geçen ilanları da döndürür.</summary>
[ApiController]
[Authorize(AppPolicies.ManageContent)]
[Route("api/admin/obituaries")]
public class AdminObituariesController(AppDbContext db, AuditLogger audit, TimeProvider clock) : ControllerBase
{
    private DateTime Now => clock.GetUtcNow().UtcDateTime;

    [HttpGet]
    public async Task<IReadOnlyList<AdminObituary>> List(CancellationToken ct)
    {
        var items = await db.Obituaries.AsNoTracking()
            .OrderByDescending(o => o.FuneralDate).ThenByDescending(o => o.CreatedAt)
            .ToListAsync(ct);
        return items.Select(ToResponse).ToList();
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<AdminObituary>> Get(Guid id, CancellationToken ct)
    {
        var item = await db.Obituaries.AsNoTracking().SingleOrDefaultAsync(o => o.Id == id, ct);
        return item is null ? NotFound() : ToResponse(item);
    }

    [HttpPost]
    public async Task<ActionResult<AdminObituary>> Create(SaveObituaryRequest request)
    {
        var item = new Obituary { FullName = "", Neighborhood = "", Mosque = "", Cemetery = "", CreatedAt = Now };
        Apply(item, request);
        db.Obituaries.Add(item);
        audit.AddCreated(AuditModule.Obituaries, item.Id, item.FullName, item.IsPublished);
        await db.SaveChangesAsync();
        return CreatedAtAction(nameof(Get), new { id = item.Id }, ToResponse(item));
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<AdminObituary>> Update(Guid id, SaveObituaryRequest request)
    {
        var item = await db.Obituaries.FindAsync(id);
        if (item is null) return NotFound();
        var wasPublished = item.IsPublished;
        Apply(item, request);
        audit.AddUpdated(AuditModule.Obituaries, item.Id, item.FullName, wasPublished, item.IsPublished);
        await db.SaveChangesAsync();
        return ToResponse(item);
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        var item = await db.Obituaries.FindAsync(id);
        if (item is null) return NotFound();
        db.Obituaries.Remove(item);
        audit.Add(AuditAction.Deleted, AuditModule.Obituaries, item.Id, item.FullName);
        await db.SaveChangesAsync();
        return NoContent();
    }

    private void Apply(Obituary item, SaveObituaryRequest request)
    {
        item.FullName = request.FullName.Trim();
        item.Age = request.Age;
        item.Neighborhood = request.Neighborhood.Trim();
        item.FuneralDate = request.FuneralDate!.Value;
        item.Status = request.Status!.Value;
        item.Mosque = request.Mosque.Trim();
        item.Cemetery = request.Cemetery.Trim();
        item.CondolenceAddress =
            string.IsNullOrWhiteSpace(request.CondolenceAddress) ? null : request.CondolenceAddress.Trim();
        item.IsPublished = request.IsPublished;
        item.UpdatedAt = Now;
    }

    private AdminObituary ToResponse(Obituary o) => new(
        o.Id, o.FullName, o.Age, o.Neighborhood, o.FuneralDate, o.Status, o.Mosque, o.Cemetery,
        o.CondolenceAddress, o.FuneralDate < Obituary.OldestVisible(Now), o.IsPublished, o.UpdatedAt);
}
