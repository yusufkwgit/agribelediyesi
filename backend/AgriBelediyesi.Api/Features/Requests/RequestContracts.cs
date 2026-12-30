using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.Requests;

/// <summary>Form olarak (multipart) gelir; dosyalar JSON'da üçte bir büyür ve bellekte tutulurdu.</summary>
public record CreateRequestRequest(
    [Required(ErrorMessage = "Konu zorunludur.")]
    RequestCategory? Category,
    [Required(ErrorMessage = "Açıklama zorunludur.")]
    [StringLength(1000, MinimumLength = 10, ErrorMessage = "Açıklama 10 ile 1000 karakter arasında olmalıdır.")]
    string Description,
    [Required(ErrorMessage = "Mahalle zorunludur.")]
    [MaxLength(150, ErrorMessage = "Mahalle en fazla 150 karakter olabilir.")]
    string Neighborhood,
    [MaxLength(300, ErrorMessage = "Konum tarifi en fazla 300 karakter olabilir.")]
    string? LocationNote,
    [MaxLength(150, ErrorMessage = "Ad soyad en fazla 150 karakter olabilir.")]
    string? FullName,
    [Required(ErrorMessage = "Telefon zorunludur.")]
    [MaxLength(20, ErrorMessage = "Geçerli bir telefon numarası girin.")]
    [RegularExpression(@"^\s*0?\s*[2-5](\s*[0-9]){9}\s*$", ErrorMessage = "Geçerli bir telefon numarası girin.")]
    string Phone,
    [MaxLength(RequestFiles.MaxPhotos, ErrorMessage = "En fazla 5 fotoğraf ekleyebilirsiniz.")]
    List<IFormFile>? Photos,
    IFormFile? Video);

/// <summary>
/// Vatandaşa dönen bilgi; ad, telefon ve konum tarifi bilerek yoktur. Takip kodu paylaşılabildiği
/// için vatandaşın kendi dosyaları kodla verilmez, yalnızca talebi gönderen hesaba açılır.
/// </summary>
/// <param name="Photos">Vatandaşın fotoğrafları; gönderen hesap değilse boştur.</param>
/// <param name="AfterPhoto">Belediyenin fotoğrafı; yanıt gibi, kodu bilen herkes görür.</param>
/// <param name="CanRate">Çözülmüş ve henüz puanlanmamış talebi soran, puan verebilecek kişiyse.</param>
public record TrackedRequest(
    string TrackingCode, RequestCategory Category, string Description, string Neighborhood,
    RequestStatus Status, string? Reply, DateTime CreatedAt, DateTime UpdatedAt,
    IReadOnlyList<Guid> Photos, Guid? AfterPhoto, int? Rating, bool CanRate)
{
    /// <param name="r">Dosyalarıyla birlikte okunmuş talep.</param>
    /// <param name="citizenId">Soran vatandaşın hesabı; girişsizse <c>null</c>.</param>
    public static TrackedRequest From(CitizenRequest r, string? citizenId)
    {
        var mayRate = MayRate(r, citizenId);
        return new(
            r.TrackingCode, r.Category, r.Description, r.Neighborhood, r.Status, r.Reply, r.CreatedAt, r.UpdatedAt,
            [.. r.Files.Where(f => f.Kind == RequestFileKind.Photo && IsVisible(r, f, citizenId))
                .OrderBy(f => f.SortOrder).Select(f => f.Id)],
            r.Files.Find(f => f.Kind == RequestFileKind.AfterPhoto && IsVisible(r, f, citizenId))?.Id,
            mayRate ? r.Rating : null,
            mayRate && r.Status == RequestStatus.Cozuldu && r.Rating is null);
    }

    public static bool IsVisible(CitizenRequest r, RequestFile file, string? citizenId) => file.Kind switch
    {
        RequestFileKind.AfterPhoto => r.Status == RequestStatus.Cozuldu,
        RequestFileKind.Photo => r.CitizenId is not null && r.CitizenId == citizenId,
        _ => false,
    };

    /// <summary>Hesapla gönderilen talebi yalnızca o hesap, girişsiz gönderileni kodu bilen puanlar.</summary>
    public static bool MayRate(CitizenRequest r, string? citizenId) =>
        r.CitizenId is null || r.CitizenId == citizenId;
}

public record RateRequestRequest(
    [Required(ErrorMessage = "Puan zorunludur.")]
    [Range(1, 5, ErrorMessage = "Puan 1 ile 5 arasında olmalıdır.")]
    int? Rating);

/// <summary>Panel listesindeki satır; iletişim bilgisi yalnızca detayda verilir.</summary>
public record AdminRequestSummary(
    Guid Id, string TrackingCode, RequestCategory Category, string Description, string Neighborhood,
    RequestStatus Status, bool HasPhoto, bool HasVideo, DateTime CreatedAt);

public record AdminRequestPage(IReadOnlyList<AdminRequestSummary> Items, int Total);

/// <param name="Photos">Fotoğrafların kimlikleri, eklendikleri sırayla.</param>
/// <param name="VideoUrl">Süreli bağlantı; bkz. <see cref="VideoLinks"/>. Video yoksa <c>null</c>.</param>
public record AdminRequest(
    Guid Id, string TrackingCode, RequestCategory Category, string Description, string Neighborhood,
    string? LocationNote, string? FullName, string Phone, IReadOnlyList<Guid> Photos,
    string? VideoUrl, Guid? AfterPhoto, int? Rating, RequestStatus Status, string? Reply,
    DateTime CreatedAt, DateTime UpdatedAt);

/// <summary>Form olarak (multipart) gelir; durum, yanıt ve fotoğraf birlikte kaydedilir.</summary>
/// <param name="AfterPhoto">Varsa öncekinin yerine geçer.</param>
public record UpdateRequestRequest(
    [Required(ErrorMessage = "Durum zorunludur.")]
    RequestStatus? Status,
    [MaxLength(2000, ErrorMessage = "Yanıt en fazla 2000 karakter olabilir.")]
    string? Reply,
    IFormFile? AfterPhoto,
    bool RemoveAfterPhoto) : IValidatableObject
{
    public IEnumerable<ValidationResult> Validate(ValidationContext context)
    {
        if (Status == RequestStatus.Reddedildi && string.IsNullOrWhiteSpace(Reply))
        {
            yield return new ValidationResult("Reddedilen talebe gerekçe yazın.", [nameof(Reply)]);
        }

        if (AfterPhoto is not null && Status != RequestStatus.Cozuldu)
        {
            yield return new ValidationResult(
                "Sonrası fotoğrafı yalnızca çözülen talebe eklenebilir.", [nameof(AfterPhoto)]);
        }
    }
}
