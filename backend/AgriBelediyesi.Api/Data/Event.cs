namespace AgriBelediyesi.Api.Data;

/// <summary>JSON'da ve veritabanında adıyla tutulur; mobildeki adlarla aynıdır.</summary>
public enum EventCategory
{
    Panel,
    Meeting,
    Theatre,
    Concert,
    Exhibition,
    Workshop,
    Festival,
    Sports,
    Other,
}

public class Event
{
    // Türkiye 2016'dan beri yıl boyunca UTC+3'tür.
    private static readonly TimeSpan TurkeyOffset = TimeSpan.FromHours(3);

    public Guid Id { get; set; }
    public required string Title { get; set; }
    public string Content { get; set; } = "";
    public EventCategory Category { get; set; }
    public required string Venue { get; set; }

    /// <summary>Sunucuya göre adres: <c>/uploads/….jpg</c>. Görsel yoksa <c>null</c>.</summary>
    public string? ImageUrl { get; set; }

    public DateTime StartsAt { get; private set; }

    /// <summary>Bilinmiyorsa <c>null</c>.</summary>
    public DateTime? EndsAt { get; private set; }

    /// <summary>
    /// Yaklaşan etkinliklerde bu ana kadar kalır: bitiş saati, yoksa başladığı
    /// günün sonu (Türkiye saatiyle).
    /// </summary>
    public DateTime VisibleUntil { get; private set; }

    /// <summary>Yalnızca yayındaki etkinlikler vatandaşa gösterilir.</summary>
    public bool IsPublished { get; set; }

    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }

    public void Schedule(DateTime startsAt, DateTime? endsAt)
    {
        StartsAt = startsAt;
        EndsAt = endsAt;
        VisibleUntil = endsAt ?? (startsAt + TurkeyOffset).Date.AddDays(1) - TurkeyOffset;
    }
}
