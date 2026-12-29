using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.Notifications;

/// <param name="TrackingCode">Yalnızca talebin sahibine döner.</param>
public record NotificationItem(
    long Id, DateTime CreatedAt, string Title, string Message, NotificationCategory Category,
    NotificationTarget? Target, Guid? TargetId, string? Url, string? TrackingCode, bool IsRead);

public record NotificationList(IReadOnlyList<NotificationItem> Items, int UnreadCount);

/// <param name="UpToId">Ekrandaki en yeni bildirim; sonradan gelenler okunmamış kalır.</param>
public record ReadAllRequest([Required] long? UpToId);

public record NotificationPreferences(
    [Required] bool? WhiteDesk,
    [Required] bool? News,
    [Required] bool? Announcements,
    [Required] bool? Tenders);

/// <param name="SentBy"><c>null</c> ise otomatik oluşmuştur.</param>
/// <param name="IsPersonal">Tek bir vatandaşa gitmiştir; kime gittiği gösterilmez.</param>
public record AdminNotification(
    long Id, DateTime CreatedAt, string Title, string Message, NotificationCategory Category,
    NotificationTarget? Target, string? Url, string? SentBy, bool IsPersonal);

public record AdminNotificationPage(IReadOnlyList<AdminNotification> Items, bool HasMore);

public record SendNotificationRequest(
    [Required(ErrorMessage = "Başlık zorunludur.")]
    [MaxLength(100, ErrorMessage = "Başlık en fazla 100 karakter olabilir.")]
    string Title,
    [Required(ErrorMessage = "Mesaj zorunludur.")]
    [MaxLength(500, ErrorMessage = "Mesaj en fazla 500 karakter olabilir.")]
    string Message,
    [Required(ErrorMessage = "Kategori seçin.")]
    NotificationCategory? Category,
    NotificationTarget? Target,
    Guid? TargetId,
    [MaxLength(1000, ErrorMessage = "Bağlantı en fazla 1000 karakter olabilir.")]
    string? Url) : IValidatableObject
{
    public IEnumerable<ValidationResult> Validate(ValidationContext context)
    {
        if (Category == NotificationCategory.WhiteDesk)
        {
            yield return new ValidationResult(
                "Beyaz Masa bildirimleri kişiye özeldir, toplu gönderilemez.", [nameof(Category)]);
        }

        var isValidTarget = Target switch
        {
            null => TargetId is null && Url is null,
            NotificationTarget.Link => TargetId is null && Url is not null,
            NotificationTarget.Request => false,
            _ => TargetId is not null && Url is null,
        };
        if (!isValidTarget)
            yield return new ValidationResult("Hedef bağlantı geçerli değil.", [nameof(Target)]);

        // Vatandaşın telefonunda açılacağından yalnızca web adresleri kabul edilir.
        if (Url is not null && (!Uri.TryCreate(Url.Trim(), UriKind.Absolute, out var uri) ||
            (uri.Scheme != Uri.UriSchemeHttps && uri.Scheme != Uri.UriSchemeHttp)))
        {
            yield return new ValidationResult(
                "Bağlantı https:// ile başlayan bir web adresi olmalıdır.", [nameof(Url)]);
        }
    }
}
