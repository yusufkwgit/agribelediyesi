using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Pharmacies;

/// <summary>Vatandaş uygulamasının okuduğu, girişsiz uç.</summary>
[ApiController]
[AllowAnonymous]
[Route("api/pharmacies")]
public class PharmaciesController(AppDbContext db, TimeProvider clock) : ControllerBase
{
    /// <summary>Şu an geçerli nöbet; gece yarısından sonra da önceki akşam başlayan nöbettir.</summary>
    [HttpGet("on-duty")]
    public async Task<DutyRosterResponse> OnDuty(CancellationToken ct)
    {
        var now = clock.GetUtcNow().UtcDateTime;
        var today = TurkeyTime.DateOf(now);
        var yesterday = today.AddDays(-1);
        var days = await db.DutyDays.AsNoTracking().Include(d => d.Pharmacies)
            .Where(d => d.Date == today || d.Date == yesterday)
            .ToListAsync(ct);

        var date = DutyDay.ActiveDate(now, days.Find(d => d.Date == yesterday)?.EndsAt);
        var day = days.Find(d => d.Date == date);
        if (day is null) return new DutyRosterResponse(date, null, null, []);
        return new DutyRosterResponse(
            date,
            TurkeyTime.ToUtc(date, day.StartsAt),
            TurkeyTime.ToUtc(date.AddDays(1), day.EndsAt),
            day.Pharmacies
                .OrderBy(p => p.District).ThenBy(p => p.Name)
                .Select(p => new PharmacyResponse(p.Name, p.District, p.Phone, p.Address))
                .ToList());
    }
}
