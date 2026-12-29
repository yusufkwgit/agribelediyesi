using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.BusRoutes;

[ApiController]
[Authorize(AppPolicies.ManageContent)]
[Route("api/admin/bus-routes")]
public class AdminBusRoutesController(AppDbContext db, AuditLogger audit) : ControllerBase
{
    [HttpGet]
    public async Task<IReadOnlyList<AdminBusRouteSummary>> List(CancellationToken ct) =>
        await db.BusRoutes.InListOrder()
            .Select(r => new AdminBusRouteSummary(r.Id, r.Code, r.Name, r.StartPoint, r.EndPoint, r.IsActive,
                r.SortOrder, r.Stops.Count, r.Schedules.Count))
            .ToListAsync(ct);

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<AdminBusRoute>> Get(Guid id, CancellationToken ct)
    {
        var route = await Find(id, ct);
        return route is null ? NotFound() : ToResponse(route);
    }

    [HttpPost]
    public async Task<ActionResult<AdminBusRoute>> Create(SaveBusRouteRequest request)
    {
        if (await IsCodeTaken(request.Code)) return CodeTaken(request.Code);
        var route = new BusRoute { Code = "", Name = "", StartPoint = "", EndPoint = "" };
        Apply(route, request);
        db.BusRoutes.Add(route);
        audit.Add(AuditAction.Created, AuditModule.BusRoutes, route.Id, NameOf(route));
        await db.SaveChangesAsync();
        return CreatedAtAction(nameof(Get), new { id = route.Id }, ToResponse(route));
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<AdminBusRoute>> Update(Guid id, SaveBusRouteRequest request)
    {
        var route = await Find(id);
        if (route is null) return NotFound();
        if (await IsCodeTaken(request.Code, id)) return CodeTaken(request.Code);
        var wasActive = route.IsActive;
        Apply(route, request);
        audit.Add(AuditAction.Updated, AuditModule.BusRoutes, route.Id, NameOf(route),
            wasActive == route.IsActive ? null : route.IsActive ? "Aktif edildi" : "Pasife alındı");
        await db.SaveChangesAsync();
        return ToResponse(route);
    }

    /// <summary>Hattı durakları ve seferleriyle siler; geçici olarak gizlemek için pasife alınır.</summary>
    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        var route = await db.BusRoutes.FindAsync(id);
        if (route is null) return NotFound();
        db.BusRoutes.Remove(route);
        audit.Add(AuditAction.Deleted, AuditModule.BusRoutes, route.Id, NameOf(route));
        await db.SaveChangesAsync();
        return NoContent();
    }

    private static string NameOf(BusRoute route) => $"{route.Code} · {route.Name}";

    private Task<BusRoute?> Find(Guid id, CancellationToken ct = default) => db.BusRoutes.AsSplitQuery()
        .Include(r => r.Stops).Include(r => r.Schedules).SingleOrDefaultAsync(r => r.Id == id, ct);

    private Task<bool> IsCodeTaken(string code, Guid? except = null)
    {
        var trimmed = code.Trim();
        return db.BusRoutes.AnyAsync(r => r.Code == trimmed && r.Id != except);
    }

    private ObjectResult CodeTaken(string code) => Problem(
        $"{code.Trim()} numaralı başka bir hat var.", statusCode: StatusCodes.Status409Conflict);

    private static void Apply(BusRoute route, SaveBusRouteRequest request)
    {
        route.Code = request.Code.Trim();
        route.Name = request.Name.Trim();
        route.StartPoint = request.StartPoint.Trim();
        route.EndPoint = request.EndPoint.Trim();
        route.Description = string.IsNullOrWhiteSpace(request.Description) ? null : request.Description.Trim();
        route.IsActive = request.IsActive;
        route.SortOrder = request.SortOrder;

        route.Stops.Clear();
        foreach (var direction in request.Stops.GroupBy(s => s.Direction!.Value))
        {
            route.Stops.AddRange(direction.Select((stop, index) => new BusStop
            {
                Direction = direction.Key,
                Order = index + 1,
                Name = stop.Name.Trim(),
                Latitude = stop.Latitude,
                Longitude = stop.Longitude,
            }));
        }

        // Anahtar saatin kendisi olduğundan yalnızca farklar yazılır.
        var wanted = request.Schedules
            .SelectMany(s => s.Departures.Select(time => (s.Direction!.Value, s.DayType!.Value, time)))
            .ToHashSet();
        route.Schedules.RemoveAll(s => !wanted.Remove((s.Direction, s.DayType, s.DepartsAt)));
        route.Schedules.AddRange(wanted.Select(s => new BusSchedule
        {
            Direction = s.Item1, DayType = s.Item2, DepartsAt = s.time,
        }));
    }

    private static AdminBusRoute ToResponse(BusRoute r) => new(
        r.Id, r.Code, r.Name, r.StartPoint, r.EndPoint, r.Description, r.IsActive, r.SortOrder,
        r.StopDtos(), r.ScheduleDtos());
}
