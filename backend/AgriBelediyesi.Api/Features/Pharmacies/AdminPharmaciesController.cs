using System.Linq.Expressions;
using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Pharmacies;

/// <summary>Panelin eczane kayıtları; nöbetler bu kayıtlardan seçilir.</summary>
[ApiController]
[Authorize(AppPolicies.ManageContent)]
[Route("api/admin/pharmacies")]
public class AdminPharmaciesController(AppDbContext db, AuditLogger audit, TimeProvider clock) : ControllerBase
{
    private static readonly Expression<Func<Pharmacy, AdminPharmacy>> Projection =
        p => new AdminPharmacy(p.Id, p.Name, p.District, p.Phone, p.Address);

    [HttpGet]
    public async Task<IReadOnlyList<AdminPharmacy>> List(CancellationToken ct) =>
        await db.Pharmacies.OrderBy(p => p.Name).Select(Projection).ToListAsync(ct);

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<AdminPharmacy>> Get(Guid id, CancellationToken ct)
    {
        var item = await db.Pharmacies.Where(p => p.Id == id).Select(Projection).SingleOrDefaultAsync(ct);
        return item is null ? NotFound() : item;
    }

    [HttpPost]
    public async Task<ActionResult<AdminPharmacy>> Create(SavePharmacyRequest request)
    {
        var item = new Pharmacy { Name = "", Phone = "", Address = "" };
        Apply(item, request);
        db.Pharmacies.Add(item);
        audit.Add(AuditAction.Created, AuditModule.Pharmacies, item.Id, item.Name);
        await db.SaveChangesAsync();
        return CreatedAtAction(nameof(Get), new { id = item.Id }, ToResponse(item));
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<AdminPharmacy>> Update(Guid id, SavePharmacyRequest request)
    {
        var item = await db.Pharmacies.FindAsync(id);
        if (item is null) return NotFound();
        Apply(item, request);
        audit.Add(AuditAction.Updated, AuditModule.Pharmacies, item.Id, item.Name);
        await db.SaveChangesAsync();
        return ToResponse(item);
    }

    /// <summary>Süren veya gelecek nöbeti olan eczane silinmez; yoksa listede fark edilmeden boşluk oluşur.</summary>
    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        var item = await db.Pharmacies.FindAsync(id);
        if (item is null) return NotFound();

        var yesterday = TurkeyTime.DateOf(clock.GetUtcNow().UtcDateTime).AddDays(-1);
        var duty = await db.DutyDays
            .Where(d => d.Date >= yesterday && d.Pharmacies.Any(p => p.Id == id))
            .OrderBy(d => d.Date).Select(d => (DateOnly?)d.Date).FirstOrDefaultAsync();
        if (duty is not null)
        {
            return Problem(statusCode: StatusCodes.Status409Conflict,
                detail: $"Eczane {duty:dd.MM.yyyy} nöbetinde kayıtlı. Önce nöbetlerinden çıkarın.");
        }

        db.Pharmacies.Remove(item);
        audit.Add(AuditAction.Deleted, AuditModule.Pharmacies, item.Id, item.Name);
        await db.SaveChangesAsync();
        return NoContent();
    }

    private static void Apply(Pharmacy item, SavePharmacyRequest request)
    {
        item.Name = request.Name.Trim();
        item.District = request.District!.Value;
        item.Phone = request.Phone.Trim();
        item.Address = request.Address.Trim();
    }

    private static AdminPharmacy ToResponse(Pharmacy p) => new(p.Id, p.Name, p.District, p.Phone, p.Address);
}
