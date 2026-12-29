using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Notifications;

/// <summary>Bildirim geçmişi ve herkese elle bildirim gönderme.</summary>
[ApiController]
[Authorize(AppPolicies.ManageContent)]
[Route("api/admin/notifications")]
public class AdminNotificationsController(
    AppDbContext db, NotificationService notifications, AuditLogger audit, IAuthorizationService authorization)
    : ControllerBase
{
    private const int PageSize = 50;

    /// <summary>
    /// En yeni önce. Beyaz Masa bildirimlerindeki takip kodu talebi okumaya yettiğinden
    /// bunlar yalnızca talepleri yönetebilen personele döner.
    /// </summary>
    /// <param name="before">Sonraki sayfa için eldeki son bildirimin <c>Id</c> değeri.</param>
    [HttpGet]
    public async Task<AdminNotificationPage> List(NotificationCategory? category, long? before, CancellationToken ct)
    {
        var query = db.Notifications.AsNoTracking();
        if (!(await authorization.AuthorizeAsync(User, AppPolicies.ManageRequests)).Succeeded)
            query = query.Where(n => n.UserId == null);
        if (category is not null) query = query.Where(n => n.Category == category);
        if (before is not null) query = query.Where(n => n.Id < before);

        var items = await query.OrderByDescending(n => n.Id).Take(PageSize + 1).ToListAsync(ct);
        return new AdminNotificationPage(items.Take(PageSize).Select(ToResponse).ToList(), items.Count > PageSize);
    }

    [HttpPost]
    public async Task<ActionResult<AdminNotification>> Send(SendNotificationRequest request)
    {
        if (!await IsPublishedAsync(request.Target, request.TargetId))
        {
            ModelState.AddModelError(nameof(request.TargetId), "Seçilen içerik yayında değil.");
            return ValidationProblem(ModelState);
        }

        var item = notifications.Add(request.Category!.Value, request.Title.Trim(), request.Message.Trim(),
            request.Target, request.TargetId, request.Url?.Trim(), sentBy: User.Identity!.Name);
        // Kimliği veritabanı verir; işlem kaydı bu yüzden başlıkla yazılır.
        audit.Add(AuditAction.Sent, AuditModule.Notifications, targetName: item.Title);
        await db.SaveChangesAsync();
        return Ok(ToResponse(item));
    }

    private Task<bool> IsPublishedAsync(NotificationTarget? target, Guid? id) => target switch
    {
        NotificationTarget.News => db.News.AnyAsync(x => x.Id == id && x.IsPublished),
        NotificationTarget.Announcement => db.Announcements.AnyAsync(x => x.Id == id && x.IsPublished),
        NotificationTarget.Tender => db.Tenders.AnyAsync(x => x.Id == id && x.IsPublished),
        _ => Task.FromResult(true),
    };

    private static AdminNotification ToResponse(Notification n) => new(
        n.Id, n.CreatedAt, n.Title, n.Message, n.Category, n.Target, n.Url, n.SentBy, n.UserId is not null);
}
