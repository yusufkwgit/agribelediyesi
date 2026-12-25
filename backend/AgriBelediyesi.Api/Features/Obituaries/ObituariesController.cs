using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Obituaries;

/// <summary>
/// Vatandaş uygulamasının okuduğu, girişsiz uç. Süresi geçen ilanlar kişisel veri
/// içerdiğinden hiçbir yoldan verilmez.
/// </summary>
[ApiController]
[AllowAnonymous]
[Route("api/obituaries")]
public class ObituariesController(AppDbContext db, TimeProvider clock) : ControllerBase
{
    /// <summary>Güncel ilanlar: cenaze günü en yeni olan önce, aynı gün içinde vakit sırasıyla.</summary>
    [HttpGet]
    public async Task<IReadOnlyList<ObituaryResponse>> List(CancellationToken ct)
    {
        var oldest = Obituary.OldestVisible(clock.GetUtcNow().UtcDateTime);
        var items = await db.Obituaries.AsNoTracking()
            .Where(o => o.IsPublished && o.FuneralDate >= oldest)
            .ToListAsync(ct);
        // Vakit veritabanında adıyla durduğu için burada sıralanır.
        return items
            .OrderByDescending(o => o.FuneralDate).ThenBy(o => o.Status).ThenBy(o => o.CreatedAt)
            .Select(o => new ObituaryResponse(
                o.FullName, o.Age, o.Neighborhood, o.FuneralDate, o.Status, o.Mosque, o.Cemetery,
                o.CondolenceAddress))
            .ToList();
    }
}
