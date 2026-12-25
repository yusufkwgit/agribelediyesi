using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.Events;

public record EventListItem(
    Guid Id, string Title, EventCategory Category, string Venue, string? ImageUrl,
    DateTime StartsAt, DateTime? EndsAt);

public record EventDetail(
    Guid Id, string Title, string Content, EventCategory Category, string Venue, string? ImageUrl,
    DateTime StartsAt, DateTime? EndsAt);

public record AdminEventListItem(
    Guid Id, string Title, EventCategory Category, string Venue, string? ImageUrl,
    DateTime StartsAt, DateTime? EndsAt, bool IsPast, bool IsPublished, DateTime UpdatedAt);

public record AdminEventDetail(
    Guid Id, string Title, string Content, EventCategory Category, string Venue, string? ImageUrl,
    DateTime StartsAt, DateTime? EndsAt, bool IsPast, bool IsPublished, DateTime UpdatedAt);

/// <param name="ImageUrl"><c>/api/admin/images</c> yanıtındaki adres.</param>
public record SaveEventRequest(
    [Required(ErrorMessage = "Başlık zorunludur.")]
    [MaxLength(200, ErrorMessage = "Başlık en fazla 200 karakter olabilir.")]
    string Title,
    [MaxLength(20000, ErrorMessage = "Açıklama en fazla 20.000 karakter olabilir.")]
    string? Content,
    [Required(ErrorMessage = "Kategori zorunludur.")]
    EventCategory? Category,
    [Required(ErrorMessage = "Yer zorunludur.")]
    [MaxLength(200, ErrorMessage = "Yer en fazla 200 karakter olabilir.")]
    string Venue,
    [Required(ErrorMessage = "Başlangıç zamanı zorunludur.")]
    [Range(typeof(DateTimeOffset), "2000-01-01T00:00:00Z", "2100-01-01T00:00:00Z",
        ParseLimitsInInvariantCulture = true, ErrorMessage = "Başlangıç zamanı geçerli değil.")]
    DateTimeOffset? StartsAt,
    [Range(typeof(DateTimeOffset), "2000-01-01T00:00:00Z", "2100-01-01T00:00:00Z",
        ParseLimitsInInvariantCulture = true, ErrorMessage = "Bitiş zamanı geçerli değil.")]
    DateTimeOffset? EndsAt,
    string? ImageUrl,
    bool IsPublished) : IValidatableObject
{
    public IEnumerable<ValidationResult> Validate(ValidationContext context)
    {
        if (EndsAt <= StartsAt) yield return new ValidationResult("Bitiş, başlangıçtan sonra olmalıdır.", [nameof(EndsAt)]);
    }
}
