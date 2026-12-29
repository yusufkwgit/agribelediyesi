using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.IdentityModel.JsonWebTokens;

namespace AgriBelediyesi.Api.Features.Notifications;

/// <summary>
/// Girişsiz kullanıcının gördüğü genel bildirimler. Okundu bilgisi ve tercihler
/// onun cihazında tutulur.
/// </summary>
[ApiController]
[AllowAnonymous]
[Route("api/notifications")]
public class NotificationsController(NotificationFeed feed) : ControllerBase
{
    [HttpGet]
    public Task<NotificationList> List(CancellationToken ct) => feed.ListAsync(null, ct);
}

/// <summary>Giriş yapan vatandaşın genel ve kişisel bildirimleri.</summary>
[ApiController]
[Authorize(AppPolicies.Citizen)]
[Route("api/citizen")]
public class CitizenNotificationsController(AppDbContext db, NotificationFeed feed) : ControllerBase
{
    private string UserId => User.FindFirst(JwtRegisteredClaimNames.Sub)!.Value;

    [HttpGet("notifications")]
    public Task<NotificationList> List(CancellationToken ct)
    {
        Response.Headers.CacheControl = "no-store";
        return feed.ListAsync(UserId, ct);
    }

    [HttpPut("notifications/{id:long}/read")]
    public async Task<IActionResult> MarkRead(long id) =>
        await feed.MarkReadAsync(UserId, id) ? NoContent() : NotFound();

    [HttpPost("notifications/read-all")]
    public async Task<IActionResult> MarkAllRead(ReadAllRequest request)
    {
        await feed.MarkAllReadAsync(UserId, request.UpToId!.Value);
        return NoContent();
    }

    [HttpGet("notification-preferences")]
    public async Task<NotificationPreferences> GetPreferences()
    {
        Response.Headers.CacheControl = "no-store";
        return ToResponse(await db.NotificationPreferences.FindAsync(UserId) ?? New());
    }

    [HttpPut("notification-preferences")]
    public async Task<NotificationPreferences> SavePreferences(NotificationPreferences request)
    {
        var item = await db.NotificationPreferences.FindAsync(UserId);
        if (item is null) db.NotificationPreferences.Add(item = New());
        item.WhiteDesk = request.WhiteDesk!.Value;
        item.News = request.News!.Value;
        item.Announcements = request.Announcements!.Value;
        item.Tenders = request.Tenders!.Value;
        await db.SaveChangesAsync();
        return ToResponse(item);
    }

    private NotificationPreference New() => new() { UserId = UserId };

    private static NotificationPreferences ToResponse(NotificationPreference p) =>
        new(p.WhiteDesk, p.News, p.Announcements, p.Tenders);
}
