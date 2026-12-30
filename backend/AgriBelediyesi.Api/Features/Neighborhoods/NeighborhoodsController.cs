using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Neighborhoods;

/// <summary>
/// Vatandaş uygulamasının okuduğu, girişsiz uç. Bütün mahalleler birlikte verilir; kişinin
/// hangi mahalleyi seçtiği cihazında kalır.
/// </summary>
[ApiController]
[AllowAnonymous]
[Route("api/neighborhoods")]
public class NeighborhoodsController(AppDbContext db, TimeProvider clock) : ControllerBase
{
    [HttpGet("status")]
    public async Task<NeighborhoodStatusResponse> Status(CancellationToken ct)
    {
        var now = clock.GetUtcNow().UtcDateTime;
        var oldestRoad = now - RoadStatus.ValidFor;
        var roads = await db.RoadStatuses.AsNoTracking()
            .Where(r => r.UpdatedAt > oldestRoad).OrderBy(r => r.Neighborhood).ToListAsync(ct);
        var oldestNotice = now - NeighborhoodNotice.WaterCutGrace;
        var notices = await db.NeighborhoodNotices.AsNoTracking()
            .Where(n => n.EndsAt > oldestNotice).OrderBy(n => n.StartsAt).ToListAsync(ct);
        return new(
            roads.Select(r => r.ToResponse()).ToList(),
            notices.Where(n => n.VisibleUntil > now).Select(n => n.ToResponse()).ToList());
    }
}
