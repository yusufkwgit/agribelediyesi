namespace AgriBelediyesi.Api.Data;

/// <summary>Merkez mahalleleri; adlar uygulamadaki <c>city_guide.json</c> ile aynıdır.</summary>
public static class Neighborhoods
{
    public static readonly IReadOnlyList<string> All =
    [
        "100. Yıl Mahallesi",
        "Abide Mahallesi",
        "Alpaslan Mahallesi",
        "Aşağıküpkıran Mahallesi",
        "Bahçelievler Mahallesi",
        "Cumhuriyet Mahallesi",
        "Fatih Mahallesi",
        "Fevzi Çakmak Mahallesi",
        "Fırat Mahallesi",
        "Gazi Mahallesi",
        "Hürriyet Mahallesi",
        "Kazım Karabekir Mahallesi",
        "Kurtuluş Mahallesi",
        "Leylek Pınar Mahallesi",
        "Mehmet Akif Ersoy Mahallesi",
        "Murat Mahallesi",
        "Sıtkıye Mahallesi",
        "Yavuz Mahallesi",
    ];
}

/// <summary>JSON'da ve veritabanında adıyla tutulur; mobildeki adlarla aynıdır.</summary>
public enum RoadState
{
    Closed,
    Working,
    Open,
}

/// <summary>Mahallenin kar ve yol durumu. Mahalle başına tek kayıt vardır.</summary>
public class RoadStatus
{
    /// <summary>
    /// Yenilenmeyen durum bu süre sonunda vatandaştan kalkar; eski bir "yol açık" bilgisi
    /// yanıltmasın.
    /// </summary>
    public static readonly TimeSpan ValidFor = TimeSpan.FromHours(12);

    public required string Neighborhood { get; set; }
    public RoadState State { get; set; }
    public string? Note { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public enum NoticeKind
{
    WaterCut,
    Winter,
}

/// <summary>Su kesintisi veya kış uyarısı. Kaydedilince hemen yayındadır.</summary>
public class NeighborhoodNotice
{
    /// <summary>Tahmini bitişi geçen kesinti, su gelmemiş olabileceği için bir süre daha görünür.</summary>
    public static readonly TimeSpan WaterCutGrace = TimeSpan.FromHours(6);

    public Guid Id { get; set; }
    public NoticeKind Kind { get; set; }
    public required string Message { get; set; }

    /// <summary>Bütün şehri kapsıyorsa <see cref="Neighborhoods"/> boştur.</summary>
    public bool IsCityWide { get; set; }

    public List<string> Neighborhoods { get; set; } = [];
    public DateTime StartsAt { get; set; }

    /// <summary>Su kesintisinde tahminidir.</summary>
    public DateTime EndsAt { get; set; }

    public DateTime UpdatedAt { get; set; }

    public DateTime VisibleUntil => Kind == NoticeKind.WaterCut ? EndsAt + WaterCutGrace : EndsAt;
}
