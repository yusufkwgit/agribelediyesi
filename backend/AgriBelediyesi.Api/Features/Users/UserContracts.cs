using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.Users;

public record AdminUser(
    string Id, string Email, string FullName, IReadOnlyList<string> Roles, bool IsActive, bool MustChangePassword);

/// <param name="TemporaryPassword">Yalnızca bu yanıtta görünür, saklanmaz.</param>
public record UserWithPassword(AdminUser User, string TemporaryPassword);

public record SaveUserRequest(
    [Required(ErrorMessage = "Ad soyad zorunludur.")]
    [MaxLength(150, ErrorMessage = "Ad soyad en fazla 150 karakter olabilir.")]
    string FullName,
    [Required(ErrorMessage = "E-posta zorunludur.")]
    [EmailAddress(ErrorMessage = "E-posta geçerli değil.")]
    [MaxLength(256, ErrorMessage = "E-posta en fazla 256 karakter olabilir.")]
    string Email,
    [Required(ErrorMessage = "En az bir yetki seçin.")]
    [MinLength(1, ErrorMessage = "En az bir yetki seçin.")]
    IReadOnlyList<string> Roles,
    bool IsActive = true) : IValidatableObject
{
    public IEnumerable<ValidationResult> Validate(ValidationContext context)
    {
        if (Roles.Except(AppRoles.All).Any()) yield return new ValidationResult("Geçersiz yetki.", [nameof(Roles)]);
    }
}
