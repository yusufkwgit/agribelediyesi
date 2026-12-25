namespace AgriBelediyesi.Api.Data;

/// <summary>Ağrı'nın ilçeleri. JSON'da ve veritabanında adıyla tutulur; istemcilerdeki adlarla aynıdır.</summary>
public enum District
{
    Merkez,
    Diyadin,
    Dogubayazit,
    Eleskirt,
    Hamur,
    Patnos,
    Taslicay,
    Tutak,
}

/// <summary>Bir kez kaydedilip nöbet günlerine seçilen eczane.</summary>
public class Pharmacy
{
    public Guid Id { get; set; }
    public required string Name { get; set; }
    public District District { get; set; }
    public required string Phone { get; set; }
    public required string Address { get; set; }
}

/// <summary>
/// Bir günün nöbeti. Akşam (tatilde sabah) başlar, ertesi sabah biter; saatler Türkiye saatidir.
/// </summary>
public class DutyDay
{
    /// <summary>Nöbeti girilmemiş günlerde devir saati.</summary>
    public static readonly TimeOnly DefaultEnd = new(8, 0);

    /// <summary>Nöbetin başladığı gün; anahtar.</summary>
    public DateOnly Date { get; set; }

    public TimeOnly StartsAt { get; set; }

    /// <summary>Ertesi günün saati.</summary>
    public TimeOnly EndsAt { get; set; }

    public List<Pharmacy> Pharmacies { get; set; } = [];

    /// <summary>
    /// Şu an geçerli nöbetin günü. Sabahki devir saatine kadar önceki günün nöbeti sürer.
    /// </summary>
    /// <param name="previousEnd">Önceki günün nöbetinin bitişi; girilmemişse <c>null</c>.</param>
    public static DateOnly ActiveDate(DateTime utcNow, TimeOnly? previousEnd)
    {
        var now = TurkeyTime.At(utcNow);
        var today = DateOnly.FromDateTime(now);
        return TimeOnly.FromDateTime(now) < (previousEnd ?? DefaultEnd) ? today.AddDays(-1) : today;
    }
}
