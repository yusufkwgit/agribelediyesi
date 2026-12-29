using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Pharmacies;

/// <summary>Panelin nöbet takvimi.</summary>
[ApiController]
[Authorize(AppPolicies.ManageContent)]
[Route("api/admin/duty-days")]
public class AdminDutyDaysController(AppDbContext db, AuditLogger audit, DutyImporter importer) : ControllerBase
{
    private const int MaxRangeDays = 92;
    private const int MaxSheetBytes = 2 * 1024 * 1024;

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

    /// <summary>Doldurulacak boş aylık tablo.</summary>
    [HttpGet("import-template")]
    public FileContentResult ImportTemplate() => File(DutySheet.CreateTemplate(),
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "nobetci-eczane-sablonu.xlsx");

    /// <summary>
    /// Aylık Excel tablosunu yükler. Dosyanın baytları doğrudan istek gövdesinde gönderilir.
    /// </summary>
    /// <param name="save"><c>false</c> ise yalnızca ne değişeceği ve hatalar döner.</param>
    [HttpPost("import")]
    [Consumes("application/octet-stream")]
    public async Task<ActionResult<DutyImportResult>> Import(bool save, CancellationToken ct)
    {
        var file = await Request.ReadFileAsync(MaxSheetBytes, ct);
        if (file is null)
        {
            return Problem(statusCode: StatusCodes.Status413PayloadTooLarge,
                detail: "Excel dosyası en fazla 2 MB olabilir.");
        }

        var result = await importer.ApplyAsync(file, ct);
        if (save && result.Errors.Count > 0)
        {
            return Problem(statusCode: StatusCodes.Status400BadRequest,
                detail: "Tabloda hatalar var. Dosyayı düzeltip yeniden seçin.");
        }

        if (save) await db.SaveChangesAsync(CancellationToken.None);
        return result;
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
            if (day is not null)
            {
                db.DutyDays.Remove(day);
                AddLog(AuditAction.Deleted, null);
            }
        }
        else
        {
            AddLog(day is null ? AuditAction.Created : AuditAction.Updated,
                string.Join(", ", pharmacies.Select(p => p.Name).Order()));
            if (day is null) db.DutyDays.Add(day = new DutyDay { Date = date });
            day.StartsAt = request.StartsAt!.Value;
            day.EndsAt = request.EndsAt!.Value;
            day.Pharmacies = pharmacies;
        }
        await db.SaveChangesAsync();
        return NoContent();

        void AddLog(AuditAction action, string? names) => audit.Add(action, AuditModule.DutyDays,
            date.ToString("yyyy-MM-dd"), date.ToString("dd'.'MM'.'yyyy"), names);
    }
}
