using System.Linq.Expressions;
using System.Security.Cryptography;

namespace AgriBelediyesi.Api.Data;

/// <summary>JSON'da ve veritabanında adıyla tutulur; istemcilerdeki adlarla aynıdır.</summary>
public enum RequestCategory
{
    Water,
    Road,
    Cleaning,
    Lighting,
    Parks,
    Transport,
    Other,
}

public enum RequestStatus
{
    Alindi,
    Inceleniyor,
    Cozuldu,
    Reddedildi,
}

/// <summary>
/// Beyaz Masa talebi. Kişisel veri içerir: yalnızca yetkili personele, takip koduyla
/// soran vatandaşa ise iletişim bilgisi ve gönderdiği dosyalar olmadan verilir.
/// </summary>
public class CitizenRequest
{
    /// <summary>Bu kadar günde sonuçlanmayan talep gecikmiş sayılır.</summary>
    public const int OverdueDays = 7;

    public Guid Id { get; set; }

    /// <summary>Talebi sorgulamanın tek anahtarı; bkz. <see cref="Data.TrackingCode"/>.</summary>
    public required string TrackingCode { get; set; }

    /// <summary>Girişli gönderildiyse vatandaş hesabı; hesap silinince boşalır.</summary>
    public string? CitizenId { get; set; }

    public RequestCategory Category { get; set; }
    public required string Description { get; set; }
    public required string Neighborhood { get; set; }
    public string? LocationNote { get; set; }
    public string? FullName { get; set; }
    public required string Phone { get; set; }

    public List<RequestFile> Files { get; set; } = [];

    public RequestStatus Status { get; set; }

    /// <summary>Personelin vatandaşa yanıtı.</summary>
    public string? Reply { get; set; }

    /// <summary>Vatandaşın çözülen talebe bir kez verdiği 1–5 arası memnuniyet puanı.</summary>
    public int? Rating { get; set; }

    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }

    public static Expression<Func<CitizenRequest, bool>> IsOverdue(DateTime utcNow)
    {
        var limit = utcNow.AddDays(-OverdueDays);
        return r => (r.Status == RequestStatus.Alindi || r.Status == RequestStatus.Inceleniyor) &&
            r.CreatedAt < limit;
    }
}

public enum RequestFileKind
{
    Photo,
    Video,

    /// <summary>Personelin çözülen talebe eklediği "Sonrası" fotoğrafı; talepte en fazla bir tanedir.</summary>
    AfterPhoto,
}

/// <summary>Talebe eklenen fotoğraf veya video; <see cref="RequestFileKind.AfterPhoto"/> dışındakiler vatandaşındır.</summary>
public class RequestFile
{
    public Guid Id { get; set; }
    public Guid RequestId { get; set; }
    public RequestFileKind Kind { get; set; }

    /// <summary>Özel klasördeki dosya adı; hiçbir yanıtta yer almaz.</summary>
    public required string FileName { get; set; }

    public int SortOrder { get; set; }
}

/// <summary>
/// Tahmin edilemeyen takip kodu: <c>BM-7K3QX-9TMWA</c>. Sıralı numara kullanılmaz;
/// kullanılsaydı başkalarının talepleri denenerek okunabilirdi.
/// </summary>
public static class TrackingCode
{
    // Birbirine benzeyen 0/O, 1/I/L ve U yoktur.
    private const string Alphabet = "23456789ABCDEFGHJKMNPQRSTVWXYZ";
    private const string Prefix = "BM";
    private const int Length = 10;

    public static string Create() => Format(RandomNumberGenerator.GetString(Alphabet, Length));

    /// <summary>Küçük harfli veya tiresiz yazılmış kodu düzeltir; kod biçiminde değilse <c>null</c>.</summary>
    public static string? Normalize(string input)
    {
        var code = new string(input.ToUpperInvariant().Where(char.IsAsciiLetterOrDigit).ToArray());
        if (code.Length == Prefix.Length + Length && code.StartsWith(Prefix)) code = code[Prefix.Length..];
        return code.Length == Length && code.All(Alphabet.Contains) ? Format(code) : null;
    }

    private static string Format(string code) => $"{Prefix}-{code[..5]}-{code[5..]}";
}
