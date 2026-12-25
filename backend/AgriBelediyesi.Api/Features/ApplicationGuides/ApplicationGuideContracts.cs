using System.ComponentModel.DataAnnotations;
using System.Linq.Expressions;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.ApplicationGuides;

/// <param name="Body">Düz metin; "- " ile başlayan satırlar maddedir.</param>
public record GuideSectionDto(string Title, string Body);

public record ApplicationGuideResponse(
    Guid Id, string Title, string? Summary, string? Phone, string? OnlineUrl, DateTime UpdatedAt,
    IReadOnlyList<GuideSectionDto> Sections);

public record AdminApplicationGuide(
    Guid Id, string Title, string? Summary, string? Phone, string? OnlineUrl, DateTime UpdatedAt,
    IReadOnlyList<GuideSectionDto> Sections, int SortOrder, bool IsPublished);

/// <summary>Rehberi başlıklarıyla birlikte, bütünüyle değiştirir. Başlıkların sırası listedeki yeridir.</summary>
public record SaveApplicationGuideRequest(
    [Required(ErrorMessage = "Rehber adı zorunludur.")]
    [MaxLength(150, ErrorMessage = "Rehber adı en fazla 150 karakter olabilir.")]
    string Title,
    [MaxLength(300, ErrorMessage = "Kısa açıklama en fazla 300 karakter olabilir.")]
    string? Summary,
    [RegularExpression(@"^\s*(\+?[0-9 ()\-]{3,20})?\s*$", ErrorMessage = "Geçerli bir telefon numarası girin.")]
    string? Phone,
    [MaxLength(1000, ErrorMessage = "Bağlantı en fazla 1000 karakter olabilir.")]
    string? OnlineUrl,
    [Required(ErrorMessage = "Başlık listesi zorunludur.")]
    IReadOnlyList<GuideSectionDto> Sections,
    [Range(0, 9999, ErrorMessage = "Sıra 0 ile 9999 arasında olmalıdır.")]
    int SortOrder,
    bool IsPublished) : IValidatableObject
{
    private const int MaxSections = 50;

    public IEnumerable<ValidationResult> Validate(ValidationContext context)
    {
        // Vatandaşın telefonunda açılacağından yalnızca web adresleri kabul edilir.
        if (!string.IsNullOrWhiteSpace(OnlineUrl) &&
            (!Uri.TryCreate(OnlineUrl.Trim(), UriKind.Absolute, out var uri) ||
             (uri.Scheme != Uri.UriSchemeHttps && uri.Scheme != Uri.UriSchemeHttp)))
        {
            yield return new ValidationResult(
                "Bağlantı https:// ile başlayan bir web adresi olmalıdır.", [nameof(OnlineUrl)]);
        }

        if (Sections.Count > MaxSections)
            yield return new ValidationResult($"Bir rehberde en fazla {MaxSections} başlık olabilir.", [nameof(Sections)]);
        if (Sections.Any(s => !IsText(s?.Title, 200) || !IsText(s?.Body, 5000)))
        {
            yield return new ValidationResult(
                "Her başlığın en fazla 200 karakterlik adı ve en fazla 5000 karakterlik metni olmalıdır.",
                [nameof(Sections)]);
        }

        if (IsPublished && Sections.Count == 0)
            yield return new ValidationResult("Yayınlamak için en az bir başlık ekleyin.", [nameof(Sections)]);
    }

    private static bool IsText(string? value, int maxLength) =>
        !string.IsNullOrWhiteSpace(value) && value.Trim().Length <= maxLength;
}

public static class ApplicationGuideMapping
{
    public static IOrderedQueryable<ApplicationGuide> InListOrder(this IQueryable<ApplicationGuide> guides) =>
        guides.OrderBy(g => g.SortOrder).ThenBy(g => g.Title);

    public static readonly Expression<Func<ApplicationGuide, ApplicationGuideResponse>> ToResponse = g =>
        new ApplicationGuideResponse(g.Id, g.Title, g.Summary, g.Phone, g.OnlineUrl, g.UpdatedAt,
            g.Sections.OrderBy(s => s.Order).Select(s => new GuideSectionDto(s.Title, s.Body)).ToList());

    public static readonly Expression<Func<ApplicationGuide, AdminApplicationGuide>> ToAdmin = g =>
        new AdminApplicationGuide(g.Id, g.Title, g.Summary, g.Phone, g.OnlineUrl, g.UpdatedAt,
            g.Sections.OrderBy(s => s.Order).Select(s => new GuideSectionDto(s.Title, s.Body)).ToList(),
            g.SortOrder, g.IsPublished);
}
