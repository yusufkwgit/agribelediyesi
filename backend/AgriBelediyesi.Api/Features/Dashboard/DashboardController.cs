using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Dashboard;

/// <summary>Bütün personele açıktır; her bölüm kendi yetki kuralıyla ayrıca denetlenir.</summary>
[ApiController]
[Authorize]
[Route("api/admin/dashboard")]
public class DashboardController(
    AppDbContext db, IAuthorizationService authorization, TimeProvider clock) : ControllerBase
{
    private const int ChartDays = 30;
    private const int RecentLogCount = 5;

    [HttpGet]
    public async Task<DashboardResponse> Get(CancellationToken ct) => new(
        await Can(AppPolicies.ManageContent) ? await Content(ct) : null,
        await Can(AppPolicies.ManageRequests) ? await Requests(ct) : null,
        await Can(AppPolicies.ViewAuditLogs) ? await RecentLogs(ct) : null);

    private DateTime Now => clock.GetUtcNow().UtcDateTime;

    private async Task<bool> Can(string policy) => (await authorization.AuthorizeAsync(User, policy)).Succeeded;

    private async Task<ContentDashboard> Content(CancellationToken ct)
    {
        var now = Now;
        var oldestObituary = Obituary.OldestVisible(now);
        // Yayımlansa da listelenmeyecek geçmiş etkinlik ve ilanlar bekleyen iş sayılmaz.
        DraftCount[] drafts =
        [
            new(AuditModule.Announcements, await db.Announcements.CountAsync(a => !a.IsPublished, ct)),
            new(AuditModule.News, await db.News.CountAsync(n => !n.IsPublished, ct)),
            new(AuditModule.Events, await db.Events.CountAsync(e => !e.IsPublished && e.VisibleUntil > now, ct)),
            new(AuditModule.Tenders, await db.Tenders.CountAsync(t => !t.IsPublished, ct)),
            new(AuditModule.Obituaries,
                await db.Obituaries.CountAsync(o => !o.IsPublished && o.FuneralDate >= oldestObituary, ct)),
            new(AuditModule.ApplicationGuides, await db.ApplicationGuides.CountAsync(g => !g.IsPublished, ct)),
        ];

        var today = TurkeyTime.DateOf(now);
        DateOnly[] dutyDates = [today, today.AddDays(1)];
        var saved = await db.DutyDays.Where(d => dutyDates.Contains(d.Date)).Select(d => d.Date).ToListAsync(ct);

        return new ContentDashboard(
            drafts.Where(d => d.Count > 0).ToList(),
            await db.Events.CountAsync(e => e.IsPublished && e.VisibleUntil > now, ct),
            dutyDates.Except(saved).ToList());
    }

    private async Task<RequestDashboard> Requests(CancellationToken ct)
    {
        var now = Now;
        var open = await db.Requests
            .Where(r => r.Status == RequestStatus.Alindi || r.Status == RequestStatus.Inceleniyor)
            .GroupBy(r => r.Status).Select(g => new { g.Key, Count = g.Count() })
            .ToDictionaryAsync(g => g.Key, g => g.Count, ct);
        var overdue = await db.Requests.CountAsync(CitizenRequest.IsOverdue(now), ct);

        var rated = db.Requests.Where(r => r.Rating != null);
        var ratingCount = await rated.CountAsync(ct);
        var average = await rated.AverageAsync(r => (double?)r.Rating, ct);

        var firstDay = TurkeyTime.DateOf(now).AddDays(1 - ChartDays);
        var start = TurkeyTime.ToUtc(firstDay, TimeOnly.MinValue);
        var recent = db.Requests.Where(r => r.CreatedAt >= start);
        var categories = await recent.GroupBy(r => r.Category)
            .Select(g => new { g.Key, Count = g.Count() }).ToListAsync(ct);
        // Kaçıncı gün olduğu Türkiye gününün başından sayılır.
        var daily = await recent.GroupBy(r => EF.Functions.DateDiffMinute(start, r.CreatedAt) / (24 * 60))
            .Select(g => new { g.Key, Count = g.Count() }).ToDictionaryAsync(g => g.Key, g => g.Count, ct);

        return new RequestDashboard(
            open.GetValueOrDefault(RequestStatus.Alindi),
            open.GetValueOrDefault(RequestStatus.Inceleniyor),
            overdue,
            CitizenRequest.OverdueDays,
            average is null ? null : new Satisfaction(average.Value, ratingCount),
            Enumerable.Range(0, ChartDays)
                .Select(day => new DailyCount(firstDay.AddDays(day), daily.GetValueOrDefault(day))).ToList(),
            categories.OrderByDescending(c => c.Count).ThenBy(c => c.Key)
                .Select(c => new CategoryCount(c.Key, c.Count)).ToList());
    }

    /// <summary>Girişler, içerik değişikliklerini listeden itmesin diye alınmaz.</summary>
    private async Task<IReadOnlyList<AuditLogItem>> RecentLogs(CancellationToken ct) => await db.AuditLogs
        .Where(a => a.Action != AuditAction.SignedIn)
        .OrderByDescending(a => a.Id)
        .Take(RecentLogCount)
        .Select(AuditLogItem.Projection)
        .ToListAsync(ct);
}
