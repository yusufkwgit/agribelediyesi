using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Pharmacies;

/// <summary>Panelin nöbet takvimi.</summary>
[ApiController]
[Authorize(AppPolicies.ManageContent)]
[Route("api/admin/duty-days")]
public class AdminDutyDaysController(AppDbContext db) : ControllerBase
{
    private const int MaxRangeDays = 92;

    /// <summary>İki tarih (dahil) arasında nöbeti girilmiş günler.</summary>
    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<AdminDutyDay>>> List(DateOnly from, DateOnly to, CancellationToken ct)
    {
        if (to < from || to.DayNumber - from.DayNumber > MaxRangeDays)
            return Problem(statusCode: StatusCodes.Status400BadRequest, detail: "Geçersiz tarih aralığı.");
        return await db.DutyDays
            .Where(d => d.Date >= from && d.Date <= to)
            .OrderBy(d => d.Date)
            .Select(d => new AdminDutyDay(d.Date, d.StartsAt, d.EndsAt, d.Pharmacies.Select(p => p.Id).ToList()))
            .ToListAsync(ct);
    }

    [HttpPut("{date}")]
    public async Task<IActionResult> Save(DateOnly date, SaveDutyDayRequest request)
    {
        var ids = request.PharmacyIds.Distinct().ToList();
        var pharmacies = await db.Pharmacies.Where(p => ids.Contains(p.Id)).ToListAsync();
        if (pharmacies.Count != ids.Count)
        {
            return Problem(statusCode: StatusCodes.Status400BadRequest,
                detail: "Seçilen eczanelerden biri silinmiş. Sayfayı yenileyin.");
        }

        var day = await db.DutyDays.Include(d => d.Pharmacies).SingleOrDefaultAsync(d => d.Date == date);
        if (pharmacies.Count == 0)
        {
            if (day is not null) db.DutyDays.Remove(day);
        }
        else
        {
            if (day is null) db.DutyDays.Add(day = new DutyDay { Date = date });
            day.StartsAt = request.StartsAt!.Value;
            day.EndsAt = request.EndsAt!.Value;
            day.Pharmacies = pharmacies;
        }
        await db.SaveChangesAsync();
        return NoContent();
    }
}
