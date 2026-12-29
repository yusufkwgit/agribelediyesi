using System.Security.Cryptography;
using Microsoft.AspNetCore.DataProtection;

namespace AgriBelediyesi.Api.Features.Requests;

/// <summary>
/// Videoyu tarayıcının kendi oynatıcısı açar ve isteğe oturum ekleyemez. Bu yüzden talebin
/// detayını görebilen personele, yalnızca o videoyu açan süreli bir bağlantı verilir.
/// </summary>
public class VideoLinks(IDataProtectionProvider protection)
{
    private static readonly TimeSpan Lifetime = TimeSpan.FromHours(1);

    private readonly ITimeLimitedDataProtector _protector =
        protection.CreateProtector("BeyazMasa.Video").ToTimeLimitedDataProtector();

    public string Create(string fileName) =>
        $"/api/requests/video/{_protector.Protect(fileName, Lifetime)}";

    /// <summary>Bağlantı değiştirilmiş veya süresi dolmuşsa <c>null</c>.</summary>
    public string? Read(string token)
    {
        try
        {
            return _protector.Unprotect(token);
        }
        catch (CryptographicException)
        {
            return null;
        }
    }
}
