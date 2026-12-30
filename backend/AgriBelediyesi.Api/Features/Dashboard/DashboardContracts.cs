using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;

namespace AgriBelediyesi.Api.Features.Dashboard;

/// <summary>Panelin ana sayfası. Kullanıcının yetkisi olmayan bölüm <c>null</c> döner.</summary>
public record DashboardResponse(
    ContentDashboard? Content, RequestDashboard? Requests, IReadOnlyList<AuditLogItem>? RecentLogs);

/// <param name="Drafts">Yalnızca taslağı olan modüller.</param>
/// <param name="UpcomingEvents">Yayında olup bitmemiş etkinlikler.</param>
/// <param name="MissingDuties">Bugün ve yarından, nöbetçi eczanesi girilmemiş olanlar.</param>
public record ContentDashboard(
    IReadOnlyList<DraftCount> Drafts, int UpcomingEvents, IReadOnlyList<DateOnly> MissingDuties);

public record DraftCount(AuditModule Module, int Count);

/// <summary>Yalnızca sayılar; vatandaşın bilgileri ve talep metni yer almaz.</summary>
/// <param name="Overdue"><paramref name="OverdueDays"/> günden uzun süredir sonuçlanmayan talepler.</param>
/// <param name="Daily">Bugün dahil son 30 gün, eskiden yeniye; talepsiz günler sıfırdır.</param>
/// <param name="Satisfaction">Bütün puanların ortalaması; hiç puan yoksa <c>null</c>.</param>
/// <param name="Categories">Aynı 30 günün konulara dağılımı, çoktan aza.</param>
public record RequestDashboard(
    int New, int InProgress, int Overdue, int OverdueDays, Satisfaction? Satisfaction,
    IReadOnlyList<DailyCount> Daily, IReadOnlyList<CategoryCount> Categories);

public record Satisfaction(double Average, int Count);

public record DailyCount(DateOnly Date, int Count);

public record CategoryCount(RequestCategory Category, int Count);
