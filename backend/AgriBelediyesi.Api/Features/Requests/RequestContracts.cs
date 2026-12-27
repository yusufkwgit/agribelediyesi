using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.Requests;

/// <param name="Photo">JSON'da base64; en fazla <see cref="Images.ImageStore.MaxUploadBytes"/>.</param>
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
    byte[]? Photo);

/// <summary>Takip koduyla dönen bilgi; ad, telefon, konum tarifi ve fotoğraf bilerek yoktur.</summary>
public record TrackedRequest(
    string TrackingCode, RequestCategory Category, string Description, string Neighborhood,
    RequestStatus Status, string? Reply, DateTime CreatedAt, DateTime UpdatedAt)
{
    public static TrackedRequest From(CitizenRequest r) => new(
        r.TrackingCode, r.Category, r.Description, r.Neighborhood, r.Status, r.Reply, r.CreatedAt, r.UpdatedAt);
}

/// <summary>Panel listesindeki satır; iletişim bilgisi yalnızca detayda verilir.</summary>
public record AdminRequestSummary(
    Guid Id, string TrackingCode, RequestCategory Category, string Description, string Neighborhood,
    RequestStatus Status, bool HasPhoto, DateTime CreatedAt);

public record AdminRequestPage(IReadOnlyList<AdminRequestSummary> Items, int Total);

public record AdminRequest(
    Guid Id, string TrackingCode, RequestCategory Category, string Description, string Neighborhood,
    string? LocationNote, string? FullName, string Phone, bool HasPhoto, RequestStatus Status, string? Reply,
    DateTime CreatedAt, DateTime UpdatedAt);

public record UpdateRequestRequest(
    [Required(ErrorMessage = "Durum zorunludur.")]
    RequestStatus? Status,
    [MaxLength(2000, ErrorMessage = "Yanıt en fazla 2000 karakter olabilir.")]
    string? Reply) : IValidatableObject
{
    public IEnumerable<ValidationResult> Validate(ValidationContext context)
    {
        if (Status == RequestStatus.Reddedildi && string.IsNullOrWhiteSpace(Reply))
        {
            yield return new ValidationResult("Reddedilen talebe gerekçe yazın.", [nameof(Reply)]);
        }
    }
}
