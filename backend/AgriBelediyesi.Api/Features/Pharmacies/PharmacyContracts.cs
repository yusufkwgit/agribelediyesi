using System.ComponentModel.DataAnnotations;
using System.Text.RegularExpressions;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.Pharmacies;

public record PharmacyResponse(string Name, District District, string Phone, string Address);

/// <summary>Geçerli nöbet. Nöbet girilmemişse saatler <c>null</c>, liste boştur.</summary>
public record DutyRosterResponse(
    DateOnly Date, DateTime? StartsAt, DateTime? EndsAt, IReadOnlyList<PharmacyResponse> Pharmacies);

public record AdminPharmacy(Guid Id, string Name, District District, string Phone, string Address);

public record AdminDutyDay(DateOnly Date, TimeOnly StartsAt, TimeOnly EndsAt, IReadOnlyList<Guid> PharmacyIds);

/// <param name="IsReplaced">Günün önceden girilmiş nöbeti tablodakiyle değişir.</param>
public record DutyImportDay(
    DateOnly Date, TimeOnly StartsAt, TimeOnly EndsAt, IReadOnlyList<string> Pharmacies, bool IsReplaced);

/// <summary>Tablonun önizlemesi veya kaydedilmiş hali. Hata varsa yalnızca <c>Errors</c> doludur.</summary>
/// <param name="Month">Ayın ilk günü.</param>
/// <param name="MissingDates">Ayın tabloda bulunmayan günleri; bunların nöbetine dokunulmaz.</param>
public record DutyImportResult(
    DateOnly? Month, IReadOnlyList<DutyImportDay> Days, IReadOnlyList<DateOnly> MissingDates,
    IReadOnlyList<AdminPharmacy> CreatedPharmacies, IReadOnlyList<AdminPharmacy> UpdatedPharmacies,
    IReadOnlyList<string> Errors);

public partial record SavePharmacyRequest(
    [Required(ErrorMessage = "Eczane adı zorunludur.")]
    [MaxLength(150, ErrorMessage = "Eczane adı en fazla 150 karakter olabilir.")]
    string Name,
    [Required(ErrorMessage = "İlçe zorunludur.")]
    District? District,
    [Required(ErrorMessage = "Telefon zorunludur.")]
    [RegularExpression(SavePharmacyRequest.PhoneRegex, ErrorMessage = "Geçerli bir telefon numarası girin.")]
    string Phone,
    [Required(ErrorMessage = "Adres zorunludur.")]
    [MaxLength(300, ErrorMessage = "Adres en fazla 300 karakter olabilir.")]
    string Address)
{
    private const string PhoneRegex = @"^\+?[0-9 ()\-]{7,20}$";

    [GeneratedRegex(PhoneRegex)]
    public static partial Regex PhonePattern();
}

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
