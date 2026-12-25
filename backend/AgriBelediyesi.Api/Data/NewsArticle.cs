namespace AgriBelediyesi.Api.Data;

/// <summary>JSON'da ve veritabanında adıyla tutulur; mobildeki adlarla aynıdır.</summary>
public enum NewsCategory
{
    Infrastructure,
    Parks,
    Social,
}

public class NewsArticle
{
    public Guid Id { get; set; }
    public required string Title { get; set; }
    public required string Summary { get; set; }
    public string Content { get; set; } = "";
    public NewsCategory Category { get; set; }

    /// <summary>Sunucuya göre adres: <c>/uploads/….jpg</c>. Görsel yoksa <c>null</c>.</summary>
    public string? ImageUrl { get; set; }

    /// <summary>Yalnızca yayındaki haberler vatandaşa gösterilir.</summary>
    public bool IsPublished { get; set; }

    /// <summary>İlk yayın anı; yayından kaldırılıp yeniden yayımlansa da değişmez.</summary>
    public DateTime? PublishedAt { get; set; }

    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}
