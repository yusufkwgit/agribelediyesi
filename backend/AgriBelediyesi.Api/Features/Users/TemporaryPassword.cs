using System.Security.Cryptography;

namespace AgriBelediyesi.Api.Features.Users;

/// <summary>Telefonda okunabilecek, tahmin edilemez tek kullanımlık şifre üretir.</summary>
public static class TemporaryPassword
{
    // 0/O, 1/l/I gibi karışan karakterler yok.
    private const string Alphabet = "ABCDEFGHJKMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789";

    /// <summary>Örnek: <c>h7Kp-Rm3x-9TqW</c></summary>
    public static string Create()
    {
        while (true)
        {
            var raw = RandomNumberGenerator.GetString(Alphabet, 12);
            if (raw.Any(char.IsUpper) && raw.Any(char.IsLower) && raw.Any(char.IsDigit))
                return $"{raw[..4]}-{raw[4..8]}-{raw[8..]}";
        }
    }
}
