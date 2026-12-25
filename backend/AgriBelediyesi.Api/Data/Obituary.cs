namespace AgriBelediyesi.Api.Data;

/// <summary>
/// Cenazenin kaldırılacağı vakit veya defnin tamamlandığı bilgisi; listede bu sırayla
/// gösterilir. JSON'da ve veritabanında adıyla tutulur; mobildeki adlarla aynıdır.
/// </summary>
public enum FuneralStatus
{
    MorningPrayer,
    NoonPrayer,
    FridayPrayer,
    AfternoonPrayer,
    Buried,
}

/// <summary>Vefat ilanı. Yakınların kişisel verisini içerir; bkz. <see cref="VisibleDays"/>.</summary>
public class Obituary
{
    /// <summary>
    /// İlan, cenaze günü dahil bu kadar gün (taziye süresi) gösterilir; sonra
    /// vatandaşın listesinden kendiliğinden kalkar.
    /// </summary>
    public const int VisibleDays = 3;

    public Guid Id { get; set; }
    public required string FullName { get; set; }
    public int? Age { get; set; }
    public required string Neighborhood { get; set; }

    /// <summary>Cenaze günü, Türkiye takvimiyle.</summary>
    public DateOnly FuneralDate { get; set; }

    public FuneralStatus Status { get; set; }
    public required string Mosque { get; set; }
    public required string Cemetery { get; set; }

    /// <summary>Aile istemezse yazılmaz.</summary>
    public string? CondolenceAddress { get; set; }

    /// <summary>Yalnızca yayındaki ilanlar vatandaşa gösterilir.</summary>
    public bool IsPublished { get; set; }

    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }

    /// <summary>Hâlâ gösterilen ilanların en eski cenaze günü.</summary>
    public static DateOnly OldestVisible(DateTime utcNow) =>
        TurkeyTime.DateOf(utcNow).AddDays(1 - VisibleDays);
}
