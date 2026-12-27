using System.ComponentModel.DataAnnotations;

namespace AgriBelediyesi.Api.Features.Citizens;

public record RegisterRequest(
    [Required(ErrorMessage = "Ad soyad zorunludur.")]
    [MaxLength(150, ErrorMessage = "Ad soyad en fazla 150 karakter olabilir.")]
    string FullName,
    [Required(ErrorMessage = "E-posta zorunludur.")]
    [EmailAddress(ErrorMessage = "E-posta geçerli değil.")]
    [MaxLength(256, ErrorMessage = "E-posta en fazla 256 karakter olabilir.")]
    string Email,
    [Required(ErrorMessage = "Şifre zorunludur.")]
    [MaxLength(128, ErrorMessage = "Şifre en fazla 128 karakter olabilir.")]
    string Password,
    [Range(typeof(bool), "true", "true", ErrorMessage = "KVKK aydınlatma metnini okuduğunuzu onaylayın.")]
    bool PrivacyNoticeRead);

/// <param name="Password">
/// Kayıttaki şifre. Başkasının sizin adresinizle açtığı bir kaydı, koduna bakıp
/// farkında olmadan onun şifresiyle doğrulamanızı önler.
/// </param>
public record ConfirmEmailRequest(
    [Required, MaxLength(256)] string Email,
    [Required, MaxLength(20)] string Code,
    [Required, MaxLength(128)] string Password);

public record CitizenLoginRequest(
    [Required, MaxLength(256)] string Email,
    [Required, MaxLength(128)] string Password);

public record CitizenTokenRequest([Required, MaxLength(200)] string RefreshToken);

public record EmailRequest(
    [Required(ErrorMessage = "E-posta zorunludur.")]
    [EmailAddress(ErrorMessage = "E-posta geçerli değil.")]
    [MaxLength(256, ErrorMessage = "E-posta en fazla 256 karakter olabilir.")]
    string Email);

public record ResetPasswordRequest(
    [Required, MaxLength(256)] string Email,
    [Required, MaxLength(20)] string Code,
    [Required, MaxLength(128)] string NewPassword);

public record CitizenChangePasswordRequest(
    [Required, MaxLength(128)] string CurrentPassword,
    [Required, MaxLength(128)] string NewPassword);

public record UpdateProfileRequest(
    [Required(ErrorMessage = "Ad soyad zorunludur.")]
    [MaxLength(150, ErrorMessage = "Ad soyad en fazla 150 karakter olabilir.")]
    string FullName);

public record DeleteAccountRequest([Required, MaxLength(128)] string Password);

public record CitizenProfile(string Email, string FullName);

public record CitizenSession(string AccessToken, string RefreshToken, CitizenProfile User);
