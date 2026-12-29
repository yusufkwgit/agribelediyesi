namespace AgriBelediyesi.Api.Data;

/// <summary>Vatandaşın ayrı ayrı kapatabildiği konular. JSON'da ve veritabanında adıyla tutulur.</summary>
public enum NotificationCategory
{
    WhiteDesk,
    News,
    Announcements,
    Tenders,
}

/// <summary>Bildirime dokununca açılan yer.</summary>
public enum NotificationTarget
{
    Request,
    News,
    Announcement,
    Tender,

    /// <summary>Dış web adresi.</summary>
    Link,
}

/// <summary>
/// Uygulama içi bildirim. Herkese giden bildirim tek satırdır; kimin göreceği okunurken
/// tercihlere göre belirlenir.
/// </summary>
public class Notification
{
    public long Id { get; set; }
    public DateTime CreatedAt { get; set; }
    public required string Title { get; set; }
    public required string Message { get; set; }
    public NotificationCategory Category { get; set; }

    /// <summary>Yalnızca bu vatandaş görür; <c>null</c> ise herkese açıktır.</summary>
    public string? UserId { get; set; }

    public NotificationTarget? Target { get; set; }

    /// <summary>Hedef içeriğin veya talebin kimliği; <see cref="NotificationTarget.Link"/> için boştur.</summary>
    public Guid? TargetId { get; set; }

    public string? Url { get; set; }

    /// <summary>Elle gönderen personelin o anki adı; otomatik bildirimde <c>null</c>.</summary>
    public string? SentBy { get; set; }
}

/// <summary>Vatandaşın bir bildirimi okuduğu bilgisi.</summary>
public class NotificationRead
{
    public required string UserId { get; set; }
    public long NotificationId { get; set; }
}

/// <summary>Kaydı olmayan vatandaş için bütün konular açıktır.</summary>
public class NotificationPreference
{
    public required string UserId { get; set; }
    public bool WhiteDesk { get; set; } = true;
    public bool News { get; set; } = true;
    public bool Announcements { get; set; } = true;
    public bool Tenders { get; set; } = true;
}
