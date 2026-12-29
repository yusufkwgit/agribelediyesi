using AgriBelediyesi.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Notifications;

/// <summary>Vatandaşın gördüğü bildirimler ve okundu bilgisi.</summary>
public class NotificationFeed(AppDbContext db, TimeProvider clock)
{
    /// <summary>Daha eski bildirimler listeden düşer.</summary>
    public const int VisibleDays = 30;

    private const int MaxItems = 100;

    /// <param name="userId">Girişsiz kullanıcıda <c>null</c>; yalnızca genel bildirimler döner.</param>
    public async Task<NotificationList> ListAsync(string? userId, CancellationToken ct)
    {
        var items = await (await VisibleAsync(userId))
            .OrderByDescending(n => n.Id)
            .Take(MaxItems)
            .Select(n => new NotificationItem(
                n.Id, n.CreatedAt, n.Title, n.Message, n.Category, n.Target, n.TargetId, n.Url,
                n.Target == NotificationTarget.Request
                    ? db.Requests.Where(r => r.Id == n.TargetId && r.CitizenId == userId)
                        .Select(r => r.TrackingCode).FirstOrDefault()
                    : null,
                db.NotificationReads.Any(r => r.NotificationId == n.Id && r.UserId == userId)))
            .ToListAsync(ct);
        return new NotificationList(items, items.Count(n => !n.IsRead));
    }

    /// <returns>Bildirim yoksa veya bu vatandaşa görünmüyorsa <c>false</c>.</returns>
    public async Task<bool> MarkReadAsync(string userId, long id)
    {
        var target = (await VisibleAsync(userId)).Where(n => n.Id == id);
        if (!await target.AnyAsync()) return false;
        await MarkAsync(userId, target);
        return true;
    }

    public async Task MarkAllReadAsync(string userId, long upToId) =>
        await MarkAsync(userId, (await VisibleAsync(userId)).Where(n => n.Id <= upToId));

    private async Task MarkAsync(string userId, IQueryable<Notification> notifications)
    {
        try
        {
            await SaveAsync();
        }
        catch (DbUpdateException)
        {
            // Aynı anda başka bir cihaz da okundu yapmıştır; kalanlar yeniden denenir.
            db.ChangeTracker.Clear();
            await SaveAsync();
        }

        async Task SaveAsync()
        {
            var unread = await notifications
                .Where(n => !db.NotificationReads.Any(r => r.NotificationId == n.Id && r.UserId == userId))
                .Select(n => n.Id).ToListAsync();
            db.NotificationReads.AddRange(
                unread.Select(id => new NotificationRead { UserId = userId, NotificationId = id }));
            await db.SaveChangesAsync();
        }
    }

    private async Task<IQueryable<Notification>> VisibleAsync(string? userId)
    {
        var oldest = clock.GetUtcNow().UtcDateTime.AddDays(-VisibleDays);
        // Yayından kaldırılan veya silinen içeriğin bildirimi boş bir sayfaya götürmesin.
        var query = db.Notifications.Where(n => n.CreatedAt >= oldest && (n.UserId == null || n.UserId == userId) &&
            (n.Target != NotificationTarget.News || db.News.Any(x => x.Id == n.TargetId && x.IsPublished)) &&
            (n.Target != NotificationTarget.Announcement ||
                db.Announcements.Any(x => x.Id == n.TargetId && x.IsPublished)) &&
            (n.Target != NotificationTarget.Tender || db.Tenders.Any(x => x.Id == n.TargetId && x.IsPublished)));

        var preference = userId is null ? null : await db.NotificationPreferences.FindAsync(userId);
        if (preference is null) return query;
        if (!preference.WhiteDesk) query = query.Where(n => n.Category != NotificationCategory.WhiteDesk);
        if (!preference.News) query = query.Where(n => n.Category != NotificationCategory.News);
        if (!preference.Announcements) query = query.Where(n => n.Category != NotificationCategory.Announcements);
        if (!preference.Tenders) query = query.Where(n => n.Category != NotificationCategory.Tenders);
        return query;
    }
}
