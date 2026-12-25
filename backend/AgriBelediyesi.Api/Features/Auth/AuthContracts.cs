using System.ComponentModel.DataAnnotations;

namespace AgriBelediyesi.Api.Features.Auth;

/// <param name="UseCookie">
/// Web paneli <c>true</c> gönderir: refresh token yanıtta değil, HttpOnly cookie'de döner.
/// </param>
public record LoginRequest(
    [Required, EmailAddress, MaxLength(256)] string Email,
    [Required, MaxLength(128)] string Password,
    bool UseCookie = false);

/// <summary>Mobil token'ı gövdede gönderir; web boş bırakır, cookie kullanılır.</summary>
public record RefreshRequest([MaxLength(200)] string? RefreshToken = null);

public record AuthResponse(
    string AccessToken,
    DateTime AccessTokenExpiresAt,
    string? RefreshToken,
    UserResponse User);

public record UserResponse(
    string Id, string Email, string FullName, IReadOnlyList<string> Roles, bool MustChangePassword);

public record ChangePasswordRequest(
    [Required, MaxLength(128)] string CurrentPassword,
    [Required, MaxLength(128)] string NewPassword,
    bool UseCookie = false);
