using System.ComponentModel.DataAnnotations;

namespace AgriBelediyesi.Api.Features.Tenders;

public record TenderResponse(
    Guid Id, string Title, string? Summary, string? Number, DateTime? TenderAt, string OfficialUrl,
    DateTime PublishedAt);

public record AdminTender(
    Guid Id, string Title, string? Summary, string? Number, DateTime? TenderAt, string OfficialUrl,
    bool IsPublished, DateTime? PublishedAt, DateTime UpdatedAt);

public record SaveTenderRequest(
    [Required(ErrorMessage = "Başlık zorunludur.")]
    [MaxLength(200, ErrorMessage = "Başlık en fazla 200 karakter olabilir.")]
    string Title,
    [MaxLength(500, ErrorMessage = "Özet en fazla 500 karakter olabilir.")]
    string? Summary,
    [MaxLength(100, ErrorMessage = "İhale numarası en fazla 100 karakter olabilir.")]
    string? Number,
    [Range(typeof(DateTimeOffset), "2000-01-01T00:00:00Z", "2100-01-01T00:00:00Z",
        ParseLimitsInInvariantCulture = true, ErrorMessage = "İhale tarihi geçerli değil.")]
    DateTimeOffset? TenderAt,
    [Required(ErrorMessage = "Resmi ilan bağlantısı zorunludur.")]
    [MaxLength(1000, ErrorMessage = "Bağlantı en fazla 1000 karakter olabilir.")]
    string OfficialUrl,
    bool IsPublished) : IValidatableObject
{
    public IEnumerable<ValidationResult> Validate(ValidationContext context)
    {
        // Vatandaşın telefonunda açılacağından yalnızca web adresleri kabul edilir.
        if (!Uri.TryCreate(OfficialUrl.Trim(), UriKind.Absolute, out var uri) ||
            (uri.Scheme != Uri.UriSchemeHttps && uri.Scheme != Uri.UriSchemeHttp))
        {
            yield return new ValidationResult(
                "Bağlantı https:// ile başlayan bir web adresi olmalıdır.", [nameof(OfficialUrl)]);
        }
    }
}
