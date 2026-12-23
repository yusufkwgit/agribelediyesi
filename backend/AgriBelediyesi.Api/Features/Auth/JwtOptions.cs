using System.ComponentModel.DataAnnotations;

namespace AgriBelediyesi.Api.Features.Auth;

public class JwtOptions
{
    public const string Section = "Jwt";

    [Required] public string Issuer { get; set; } = "";
    [Required] public string Audience { get; set; } = "";

    /// <summary>İmza anahtarı. Depoya yazılmaz; ortam ayarından gelir.</summary>
    [Required, MinLength(32)] public string Key { get; set; } = "";

    [Range(1, 60)] public int AccessTokenMinutes { get; set; } = 15;
    [Range(1, 90)] public int RefreshTokenDays { get; set; } = 14;
}
