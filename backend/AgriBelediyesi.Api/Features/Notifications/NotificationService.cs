using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.Notifications;

/// <summary>
/// Bütün bildirimler buradan oluşur ve çağıranın <c>SaveChangesAsync</c> çağrısıyla,
/// bildirilen değişiklikle birlikte yazılır. Telefona anlık bildirim (FCM) eklenirse
/// gönderici, <c>Notifications</c> tablosuna yazılan yeni satırları okumalıdır; gönderim
/// hatası böylece içeriğin kaydedilmesini engellemez.
/// </summary>
public class NotificationService(AppDbContext db, TimeProvider clock)
{
    public Notification Add(
        NotificationCategory category, string title, string message, NotificationTarget? target = null,
        Guid? targetId = null, string? url = null, string? userId = null, string? sentBy = null)
    {
        var notification = new Notification
        {
            CreatedAt = clock.GetUtcNow().UtcDateTime,
            Title = title,
            Message = message,
            Category = category,
            Target = target,
            TargetId = targetId,
            Url = url,
            UserId = userId,
            SentBy = sentBy,
        };
        db.Notifications.Add(notification);
        return notification;
    }

    /// <summary>
    /// İçerik ilk kez yayımlandıysa bildirir. Yayından kaldırılıp yeniden yayımlanan veya
    /// yayındayken düzenlenen içerik ikinci kez bildirilmez.
    /// </summary>
    /// <param name="firstPublishedAt">Kaydetmeden önceki ilk yayın anı.</param>
    public void AddIfFirstPublished(NewsArticle item, DateTime? firstPublishedAt)
    {
        if (item.IsPublished && firstPublishedAt is null)
            Add(NotificationCategory.News, item.Title, item.Summary, NotificationTarget.News, item.Id);
    }

    /// <inheritdoc cref="AddIfFirstPublished(NewsArticle, DateTime?)"/>
    public void AddIfFirstPublished(Announcement item, DateTime? firstPublishedAt)
    {
        if (item.IsPublished && firstPublishedAt is null)
        {
            Add(NotificationCategory.Announcements, item.Title, item.Summary, NotificationTarget.Announcement,
                item.Id);
        }
    }

    /// <inheritdoc cref="AddIfFirstPublished(NewsArticle, DateTime?)"/>
    public void AddIfFirstPublished(Tender item, DateTime? firstPublishedAt)
    {
        if (item.IsPublished && firstPublishedAt is null)
        {
            Add(NotificationCategory.Tenders, item.Title, item.Summary ?? "Yeni ihale ilanı yayımlandı.",
                NotificationTarget.Tender, item.Id);
        }
    }

    public void AddRequestCreated(CitizenRequest request) =>
        AddForRequest(request, "Talebiniz alındı", "talebiniz Beyaz Masa'ya ulaştı.");

    /// <summary>
    /// Durum değişikliği ve yanıt tek bildirimde toplanır. Yanıtın metni kişisel bilgi
    /// içerebileceğinden yazılmaz; talep sayfasında okunur.
    /// </summary>
    public void AddRequestUpdated(CitizenRequest request, RequestStatus oldStatus, string? oldReply)
    {
        var hasNewReply = request.Reply is not null && request.Reply != oldReply;
        if (request.Status != oldStatus)
        {
            var (title, message) = request.Status switch
            {
                RequestStatus.Inceleniyor => ("Talebiniz inceleniyor", "talebiniz incelemeye alındı."),
                RequestStatus.Cozuldu => ("Talebiniz çözüldü", "talebiniz çözüldü olarak işaretlendi."),
                RequestStatus.Reddedildi => ("Talebiniz reddedildi", "talebiniz olumsuz sonuçlandı."),
                _ => ("Talebinizin durumu değişti", "talebiniz yeniden sıraya alındı."),
            };
            AddForRequest(request, title,
                hasNewReply ? $"{message} Belediyenin yanıtını okumak için dokunun." : message);
        }
        else if (hasNewReply)
        {
            AddForRequest(request, "Talebinize yanıt verildi",
                "talebinize belediye yanıt yazdı. Okumak için dokunun.");
        }
    }

    /// <summary>Hesapsız gönderilen talebin bildirim gidecek bir sahibi yoktur.</summary>
    private void AddForRequest(CitizenRequest request, string title, string message)
    {
        if (request.CitizenId is null) return;
        Add(NotificationCategory.WhiteDesk, title, $"{request.TrackingCode} kodlu {message}",
            NotificationTarget.Request, request.Id, userId: request.CitizenId);
    }
}
