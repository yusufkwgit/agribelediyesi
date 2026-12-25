namespace AgriBelediyesi.Api.Data;

/// <summary>Hattın yönü. JSON'da ve veritabanında adıyla tutulur; istemcilerdeki adlarla aynıdır.</summary>
public enum BusDirection
{
    /// <summary>Başlangıçtan bitişe.</summary>
    Gidis,

    /// <summary>Bitişten başlangıca.</summary>
    Donus,
}

/// <summary>Sefer saatlerinin ayrıldığı gün türü.</summary>
public enum DayType
{
    HaftaIci,
    Cumartesi,
    Pazar,
}

/// <summary>Şehir içi otobüs hattı. Yalnızca aktif hatlar vatandaşa görünür.</summary>
public class BusRoute
{
    public Guid Id { get; set; }

    /// <summary>Araçta yazan hat numarası; tekildir.</summary>
    public required string Code { get; set; }

    public required string Name { get; set; }
    public required string StartPoint { get; set; }
    public required string EndPoint { get; set; }
    public string? Description { get; set; }
    public bool IsActive { get; set; }

    /// <summary>Listedeki yeri; küçük olan önce gelir, eşitlikte hat numarasına bakılır.</summary>
    public int SortOrder { get; set; }

    public List<BusStop> Stops { get; set; } = [];
    public List<BusSchedule> Schedules { get; set; } = [];
}

/// <summary>Hattın bir yönündeki durak.</summary>
public class BusStop
{
    public Guid Id { get; set; }
    public Guid BusRouteId { get; set; }
    public BusDirection Direction { get; set; }

    /// <summary>Yön içindeki sırası; 1'den başlar.</summary>
    public int Order { get; set; }

    public required string Name { get; set; }
    public double? Latitude { get; set; }
    public double? Longitude { get; set; }
}

/// <summary>Yönün ilk durağından bir kalkış; Türkiye saatidir. Bütün alanlar birlikte anahtardır.</summary>
public class BusSchedule
{
    public Guid BusRouteId { get; set; }
    public BusDirection Direction { get; set; }
    public DayType DayType { get; set; }
    public TimeOnly DepartsAt { get; set; }
}
