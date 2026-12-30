namespace AgriBelediyesi.Api.Data;

/// <summary>JSON'da ve veritabanında adıyla tutulur; paneldeki adlarla aynıdır.</summary>
public enum AuditModule
{
    Announcements,
    News,
    Events,
    Tenders,
    Obituaries,
    Pharmacies,
    DutyDays,
    BusRoutes,
    ApplicationGuides,
    Requests,
    Notifications,
    Neighborhoods,
    Users,
    Sessions,
}

public enum AuditAction
{
    Created,
    Updated,
    Imported,
    Published,
    Unpublished,
    Deleted,
    Sent,
    Viewed,
    PasswordReset,
    PasswordChanged,
    SignedIn,
    SignInFailed,
}

/// <summary>
/// Personelin panelde yaptığı işlem. Kayıtlar değiştirilmez, yalnızca saklama süresi
/// dolunca silinir. Adlar, kullanıcı veya içerik sonradan değişse de okunabilsin diye işlem
/// anındaki haliyle saklanır.
/// Şifre, vatandaşın kişisel bilgisi ve talep metni yazılmaz.
/// </summary>
public class AuditLog
{
    public long Id { get; set; }
    public DateTime CreatedAt { get; set; }
    public required string UserId { get; set; }
    public required string UserName { get; set; }
    public AuditModule Module { get; set; }
    public AuditAction Action { get; set; }
    public string? TargetId { get; set; }

    /// <summary>İçeriğin başlığı, kullanıcının adı veya talebin takip kodu.</summary>
    public string? TargetName { get; set; }

    /// <summary>Örnek: <c>Durum: Alındı → Çözüldü</c></summary>
    public string? Detail { get; set; }
}
