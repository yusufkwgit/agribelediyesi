namespace AgriBelediyesi.Api.Data;

/// <summary>İhale ilanı. İlan metni ve şartname resmi sayfadadır.</summary>
public class Tender
{
    public Guid Id { get; set; }
    public required string Title { get; set; }
    public string? Summary { get; set; }

    /// <summary>İhale (evrak) numarası.</summary>
    public string? Number { get; set; }

    /// <summary>İhalenin yapılacağı an; bilinmiyorsa <c>null</c>.</summary>
    public DateTime? TenderAt { get; set; }

    public required string OfficialUrl { get; set; }

    /// <summary>Yalnızca yayındaki ilanlar vatandaşa gösterilir.</summary>
    public bool IsPublished { get; set; }

    /// <summary>İlk yayın anı; yayından kaldırılıp yeniden yayımlansa da değişmez.</summary>
    public DateTime? PublishedAt { get; set; }

    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}
