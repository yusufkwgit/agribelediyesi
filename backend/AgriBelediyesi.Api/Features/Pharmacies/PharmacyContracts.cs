using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.Pharmacies;

public record PharmacyResponse(string Name, District District, string Phone, string Address);

/// <summary>Geçerli nöbet. Nöbet girilmemişse saatler <c>null</c>, liste boştur.</summary>
public record DutyRosterResponse(
    DateOnly Date, DateTime? StartsAt, DateTime? EndsAt, IReadOnlyList<PharmacyResponse> Pharmacies);

public record AdminPharmacy(Guid Id, string Name, District District, string Phone, string Address);

public record AdminDutyDay(DateOnly Date, TimeOnly StartsAt, TimeOnly EndsAt, IReadOnlyList<Guid> PharmacyIds);

public record SavePharmacyRequest(
    [Required(ErrorMessage = "Eczane adı zorunludur.")]
    [MaxLength(150, ErrorMessage = "Eczane adı en fazla 150 karakter olabilir.")]
    string Name,
    [Required(ErrorMessage = "İlçe zorunludur.")]
    District? District,
    [Required(ErrorMessage = "Telefon zorunludur.")]
    [RegularExpression(@"^\+?[0-9 ()\-]{7,20}$", ErrorMessage = "Geçerli bir telefon numarası girin.")]
    string Phone,
    [Required(ErrorMessage = "Adres zorunludur.")]
    [MaxLength(300, ErrorMessage = "Adres en fazla 300 karakter olabilir.")]
    string Address);

/// <summary>Günün nöbetini bütünüyle değiştirir; boş liste nöbeti siler.</summary>
public record SaveDutyDayRequest(
    [Required(ErrorMessage = "Başlangıç saati zorunludur.")]
    TimeOnly? StartsAt,
    [Required(ErrorMessage = "Bitiş saati zorunludur.")]
    TimeOnly? EndsAt,
    [Required(ErrorMessage = "Eczane listesi zorunludur.")]
    IReadOnlyList<Guid> PharmacyIds) : IValidatableObject
{
    public IEnumerable<ValidationResult> Validate(ValidationContext context)
    {
        // Eşit saatler 24 saatlik nöbettir.
        if (EndsAt > StartsAt)
        {
            yield return new ValidationResult(
                "Nöbet ertesi sabah biter; bitiş saati başlangıçtan geç olamaz.", [nameof(EndsAt)]);
        }
    }
}
