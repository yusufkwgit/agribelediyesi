using System.Security.Cryptography;
using System.Text;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.Auth;

/// <summary>
/// Oturumu kullanıcının güvenlik damgasına bağlar. Şifre, rol veya durum değişince
/// damga yenilenir ve daha önce verilmiş bütün token'lar anında geçersiz olur.
/// Damganın kendisi gizli olduğundan token'a özeti yazılır.
/// </summary>
public static class SessionStamp
{
    public static string Of(AppUser user) => Of(user.SecurityStamp);

    public static string Of(string? securityStamp) =>
        Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(securityStamp ?? "")));
}
