namespace AgriBelediyesi.Api.Data;

/// <summary>JSON'da ve veritabanında adıyla tutulur; mobildeki adlarla aynıdır.</summary>
public enum AnnouncementCategory
{
    Infrastructure,
    Tax,
    Zoning,
    Tender,
}

public class Announcement
{
    public Guid Id { get; set; }
    public required string Title { get; set; }
    public required string Summary { get; set; }
    public string Content { get; set; } = "";
    public AnnouncementCategory Category { get; set; }

    /// <summary>Yalnızca yayındaki duyurular vatandaşa gösterilir.</summary>
    public bool IsPublished { get; set; }

    /// <summary>İlk yayın anı; yayından kaldırılıp yeniden yayımlansa da değişmez.</summary>
    public DateTime? PublishedAt { get; set; }

    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}
