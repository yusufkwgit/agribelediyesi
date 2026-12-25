using System.Globalization;
using System.Text;
using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.BusRoutes;

/// <summary>Vatandaş uygulamasının okuduğu, girişsiz uçlar. Pasif hatlar görünmez.</summary>
[ApiController]
[AllowAnonymous]
[Route("api/bus-routes")]
public class BusRoutesController(AppDbContext db) : ControllerBase
{
    /// <param name="search">Hat numarası, adı, uçları veya durak adı; harf büyüklüğü ve aksan fark etmez.</param>
    [HttpGet]
    public async Task<IReadOnlyList<BusRouteSummary>> List(string? search, CancellationToken ct)
    {
        var routes = await db.BusRoutes.Where(r => r.IsActive).InListOrder()
            .Select(r => new BusRouteSummary(
                r.Id, r.Code, r.Name, r.StartPoint, r.EndPoint, r.Stops.Select(s => s.Name).Distinct().ToList()))
            .ToListAsync(ct);

        // Şehirdeki hat sayısı azdır; Türkçe harfler SQL yerine burada eşlenir.
        var text = Fold(search ?? "");
        return text.Length == 0
            ? routes
            : routes.Where(r => r.StopNames.Concat([$"{r.Code} {r.Name}", r.StartPoint, r.EndPoint])
                .Any(value => Fold(value).Contains(text))).ToList();
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<BusRouteDetail>> Get(Guid id, CancellationToken ct)
    {
        var route = await db.BusRoutes.AsNoTracking().AsSplitQuery()
            .Include(r => r.Stops).Include(r => r.Schedules)
            .SingleOrDefaultAsync(r => r.Id == id && r.IsActive, ct);
        return route is null
            ? NotFound()
            : new BusRouteDetail(route.Id, route.Code, route.Name, route.StartPoint, route.EndPoint,
                route.Description, route.StopDtos(), route.ScheduleDtos());
    }

    /// <summary>İstemcilerdeki aramayla aynı eşleme: "ÜNİVERSİTE" → "universite".</summary>
    private static string Fold(string text)
    {
        var letters = text.Trim().Normalize(NormalizationForm.FormD)
            .Where(c => CharUnicodeInfo.GetUnicodeCategory(c) != UnicodeCategory.NonSpacingMark)
            .Select(c => c == 'ı' ? 'i' : char.ToLowerInvariant(c));
        return string.Concat(letters);
    }
}
