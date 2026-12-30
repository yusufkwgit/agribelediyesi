using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Neighborhoods;

/// <summary>Yönetim panelinin uçları; süresi geçen kayıtları da döndürür.</summary>
[ApiController]
[Authorize(AppPolicies.ManageContent)]
[Route("api/admin/neighborhoods")]
public class AdminNeighborhoodsController(AppDbContext db, AuditLogger audit, TimeProvider clock) : ControllerBase
{
    private const int MaxTargetLength = 200;

    private DateTime Now => clock.GetUtcNow().UtcDateTime;

    /// <summary>Bütün mahalleler, durumu girilmemiş olanlarla birlikte.</summary>
    [HttpGet("roads")]
    public async Task<IReadOnlyList<AdminRoad>> Roads(CancellationToken ct)
    {
        var roads = await db.RoadStatuses.AsNoTracking().ToDictionaryAsync(r => r.Neighborhood, ct);
        return Data.Neighborhoods.All.Select(name =>
        {
            var road = roads.GetValueOrDefault(name)?.ToResponse();
            return new AdminRoad(name, road, road is not null && road.ValidUntil <= Now);
        }).ToList();
    }

    /// <summary>Seçilen mahallelerin durumunu birlikte değiştirir.</summary>
    [HttpPut("roads")]
    public async Task<IReadOnlyList<AdminRoad>> SaveRoads(SaveRoadsRequest request)
    {
        var names = request.Neighborhoods.Distinct().ToList();
        var existing = await db.RoadStatuses.Where(r => names.Contains(r.Neighborhood)).ToListAsync();
        if (request.State is { } state)
        {
            foreach (var name in names)
            {
                var road = existing.Find(r => r.Neighborhood == name);
                if (road is null) db.RoadStatuses.Add(road = new RoadStatus { Neighborhood = name });
                road.State = state;
                road.Note = string.IsNullOrWhiteSpace(request.Note) ? null : request.Note.Trim();
                road.UpdatedAt = Now;
            }
        }
        else
        {
            db.RoadStatuses.RemoveRange(existing);
        }

        audit.Add(request.State is null ? AuditAction.Deleted : AuditAction.Updated, AuditModule.Neighborhoods,
            targetName: names.Count == Data.Neighborhoods.All.Count ? "Bütün mahalleler" : Shorten(names),
            detail: $"Yol durumu: {Label(request.State)}");
        await db.SaveChangesAsync();
        return await Roads(CancellationToken.None);
    }

    [HttpGet("notices")]
    public async Task<IReadOnlyList<NoticeResponse>> Notices(CancellationToken ct)
    {
        var items = await db.NeighborhoodNotices.AsNoTracking().OrderByDescending(n => n.StartsAt).ToListAsync(ct);
        return items.Select(n => n.ToResponse()).ToList();
    }

    [HttpGet("notices/{id:guid}")]
    public async Task<ActionResult<NoticeResponse>> Notice(Guid id, CancellationToken ct)
    {
        var item = await db.NeighborhoodNotices.AsNoTracking().SingleOrDefaultAsync(n => n.Id == id, ct);
        return item is null ? NotFound() : item.ToResponse();
    }

    [HttpPost("notices")]
    public async Task<ActionResult<NoticeResponse>> Create(SaveNoticeRequest request)
    {
        var item = new NeighborhoodNotice { Message = "" };
        Apply(item, request);
        db.NeighborhoodNotices.Add(item);
        AddAudit(AuditAction.Created, item);
        await db.SaveChangesAsync();
        return CreatedAtAction(nameof(Notice), new { id = item.Id }, item.ToResponse());
    }

    [HttpPut("notices/{id:guid}")]
    public async Task<ActionResult<NoticeResponse>> Update(Guid id, SaveNoticeRequest request)
    {
        var item = await db.NeighborhoodNotices.FindAsync(id);
        if (item is null) return NotFound();
        Apply(item, request);
        AddAudit(AuditAction.Updated, item);
        await db.SaveChangesAsync();
        return item.ToResponse();
    }

    [HttpDelete("notices/{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        var item = await db.NeighborhoodNotices.FindAsync(id);
        if (item is null) return NotFound();
        db.NeighborhoodNotices.Remove(item);
        AddAudit(AuditAction.Deleted, item);
        await db.SaveChangesAsync();
        return NoContent();
    }

    private void Apply(NeighborhoodNotice item, SaveNoticeRequest request)
    {
        item.Kind = request.Kind!.Value;
        item.Message = request.Message.Trim();
        item.IsCityWide = request.IsCityWide;
        item.Neighborhoods = request.IsCityWide ? [] : request.Neighborhoods!.Distinct().ToList();
        item.StartsAt = request.StartsAt!.Value.UtcDateTime;
        item.EndsAt = request.EndsAt!.Value.UtcDateTime;
        item.UpdatedAt = Now;
    }

    private void AddAudit(AuditAction action, NeighborhoodNotice item) => audit.Add(
        action, AuditModule.Neighborhoods, item.Id,
        item.Kind == NoticeKind.WaterCut ? "Su kesintisi" : "Kış uyarısı",
        item.IsCityWide ? "Bütün şehir" : string.Join(", ", item.Neighborhoods));

    private static string Shorten(List<string> names)
    {
        var text = string.Join(", ", names);
        return text.Length > MaxTargetLength ? text[..(MaxTargetLength - 1)] + "…" : text;
    }

    private static string Label(RoadState? state) => state switch
    {
        RoadState.Closed => "Kapalı",
        RoadState.Working => "Ekip çalışıyor",
        RoadState.Open => "Yol açık",
        _ => "Kaldırıldı",
    };
}
