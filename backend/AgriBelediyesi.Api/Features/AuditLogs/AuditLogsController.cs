using System.Linq.Expressions;
using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.AuditLogs;

public record AuditLogItem(
    long Id, DateTime CreatedAt, string UserName, AuditModule Module, AuditAction Action, string? TargetName,
    string? Detail)
{
    public static readonly Expression<Func<AuditLog, AuditLogItem>> Projection =
        a => new AuditLogItem(a.Id, a.CreatedAt, a.UserName, a.Module, a.Action, a.TargetName, a.Detail);
}

public record AuditLogPage(IReadOnlyList<AuditLogItem> Items, bool HasMore);

/// <summary>İşlem kayıtları. Yalnızca okunur; değiştiren veya silen bir uç bilerek yoktur.</summary>
[ApiController]
[Authorize(AppPolicies.ViewAuditLogs)]
[Route("api/admin/audit-logs")]
public class AuditLogsController(AppDbContext db) : ControllerBase
{
    private const int PageSize = 50;

    /// <summary>En yeni kayıt önce.</summary>
    /// <param name="from">Türkiye saatiyle ilk gün.</param>
    /// <param name="to">Türkiye saatiyle son gün (dahil).</param>
    /// <param name="before">Sonraki sayfa için eldeki son kaydın <c>Id</c> değeri.</param>
    [HttpGet]
    public async Task<AuditLogPage> List(
        string? userId, AuditModule? module, DateOnly? from, DateOnly? to, long? before, CancellationToken ct)
    {
        var query = db.AuditLogs.AsNoTracking();
        if (userId is not null) query = query.Where(a => a.UserId == userId);
        if (module is not null) query = query.Where(a => a.Module == module);
        if (from is not null)
        {
            var start = TurkeyTime.ToUtc(from.Value, TimeOnly.MinValue);
            query = query.Where(a => a.CreatedAt >= start);
        }

        if (to is not null)
        {
            var end = TurkeyTime.EndOf(to.Value);
            query = query.Where(a => a.CreatedAt < end);
        }

        if (before is not null) query = query.Where(a => a.Id < before);

        var items = await query
            .OrderByDescending(a => a.Id)
            .Take(PageSize + 1)
            .Select(AuditLogItem.Projection)
            .ToListAsync(ct);
        return new AuditLogPage(items.Take(PageSize).ToList(), items.Count > PageSize);
    }
}
