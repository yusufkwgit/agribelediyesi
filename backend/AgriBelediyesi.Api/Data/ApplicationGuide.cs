namespace AgriBelediyesi.Api.Data;

/// <summary>Bir belediye işlemine nasıl başvurulacağını anlatan rehber.</summary>
public class ApplicationGuide
{
    public Guid Id { get; set; }
    public required string Title { get; set; }
    public string? Summary { get; set; }

    /// <summary>İşlemi yapan birimin telefonu; yoksa uygulama santrali gösterir.</summary>
    public string? Phone { get; set; }

    /// <summary>İşlemin internetten yapıldığı resmi sayfa.</summary>
    public string? OnlineUrl { get; set; }

    /// <summary>Listedeki yeri; küçük olan önce gelir, eşitlikte başlığa bakılır.</summary>
    public int SortOrder { get; set; }

    /// <summary>Yalnızca yayındaki rehberler vatandaşa gösterilir.</summary>
    public bool IsPublished { get; set; }

    public DateTime UpdatedAt { get; set; }

    public List<ApplicationGuideSection> Sections { get; set; } = [];
}

/// <summary>Rehberin açılır başlığı, örneğin "Gerekli belgeler".</summary>
public class ApplicationGuideSection
{
    public Guid Id { get; set; }
    public Guid ApplicationGuideId { get; set; }

    /// <summary>Rehber içindeki sırası; 1'den başlar.</summary>
    public int Order { get; set; }

    public required string Title { get; set; }

    /// <summary>Düz metin; "- " ile başlayan satırlar madde olarak gösterilir.</summary>
    public required string Body { get; set; }
}
