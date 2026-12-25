namespace AgriBelediyesi.Api.Data;

/// <summary>Gün ve saatler için Türkiye saati; 2016'dan beri yıl boyunca UTC+3'tür.</summary>
public static class TurkeyTime
{
    private static readonly TimeSpan Offset = TimeSpan.FromHours(3);

    /// <summary>Gün ve saat alanları Türkiye saatini taşır.</summary>
    public static DateTime At(DateTime utc) => DateTime.SpecifyKind(utc + Offset, DateTimeKind.Unspecified);

    public static DateOnly DateOf(DateTime utc) => DateOnly.FromDateTime(At(utc));

    public static DateTime ToUtc(DateOnly date, TimeOnly time) =>
        DateTime.SpecifyKind(date.ToDateTime(time) - Offset, DateTimeKind.Utc);

    /// <summary>Günün bittiği (ertesi günün başladığı) an, UTC.</summary>
    public static DateTime EndOf(DateOnly date) => ToUtc(date.AddDays(1), TimeOnly.MinValue);
}
