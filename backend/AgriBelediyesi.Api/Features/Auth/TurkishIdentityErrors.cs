using Microsoft.AspNetCore.Identity;

namespace AgriBelediyesi.Api.Features.Auth;

public class TurkishIdentityErrors : IdentityErrorDescriber
{
    public override IdentityError DuplicateEmail(string email) =>
        New(nameof(DuplicateEmail), "Bu e-posta başka bir kullanıcıda kayıtlı.");

    // Kullanıcı adı e-postanın aynısıdır.
    public override IdentityError DuplicateUserName(string userName) => DuplicateEmail(userName);

    public override IdentityError InvalidEmail(string? email) =>
        New(nameof(InvalidEmail), "E-posta geçerli değil.");

    public override IdentityError InvalidUserName(string? userName) => InvalidEmail(userName);

    public override IdentityError PasswordMismatch() =>
        New(nameof(PasswordMismatch), "Mevcut şifre hatalı.");

    public override IdentityError PasswordTooShort(int length) =>
        New(nameof(PasswordTooShort), $"Şifre en az {length} karakter olmalıdır.");

    public override IdentityError PasswordRequiresDigit() =>
        New(nameof(PasswordRequiresDigit), "Şifrede en az bir rakam olmalıdır.");

    public override IdentityError PasswordRequiresLower() =>
        New(nameof(PasswordRequiresLower), "Şifrede en az bir küçük harf olmalıdır.");

    public override IdentityError PasswordRequiresUpper() =>
        New(nameof(PasswordRequiresUpper), "Şifrede en az bir büyük harf olmalıdır.");

    public override IdentityError PasswordRequiresNonAlphanumeric() =>
        New(nameof(PasswordRequiresNonAlphanumeric), "Şifrede en az bir özel karakter olmalıdır.");

    public override IdentityError ConcurrencyFailure() =>
        New(nameof(ConcurrencyFailure), "Kayıt bu sırada değişti. Yeniden deneyin.");

    public override IdentityError DefaultError() =>
        New(nameof(DefaultError), "Bir sorun oluştu. Yeniden deneyin.");

    private static IdentityError New(string code, string description) =>
        new() { Code = code, Description = description };
}
