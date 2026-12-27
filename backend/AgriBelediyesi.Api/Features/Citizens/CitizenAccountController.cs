using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Email;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.JsonWebTokens;

namespace AgriBelediyesi.Api.Features.Citizens;

/// <summary>
/// Mobil uygulamadaki vatandaş hesabı. Personel hesapları buradan giriş yapamaz,
/// vatandaş hesapları da panele giremez. Yanıtlar bir e-postanın kayıtlı olup
/// olmadığını açığa vurmaz; bunu yalnızca adresin sahibi iletiden öğrenir.
/// </summary>
[ApiController]
[Authorize(AppPolicies.Citizen)]
[Route("api/citizen")]
public class CitizenAccountController(
    AppDbContext db,
    UserManager<AppUser> users,
    SignInManager<AppUser> signIn,
    TokenService tokens,
    AccountCodes codes,
    IEmailSender email,
    TimeProvider clock) : ControllerBase
{
    public const string RateLimit = "citizen-account";
    private static readonly TimeSpan UnconfirmedLifetime = TimeSpan.FromDays(1);

    /// <summary>Hesabı açar ve doğrulama kodu gönderir. Doğrulanmamış eski kaydın üzerine yazar.</summary>
    [AllowAnonymous]
    [EnableRateLimiting(RateLimit)]
    [HttpPost("register")]
    public async Task<IActionResult> Register(RegisterRequest request)
    {
        if (!email.IsAvailable) return EmailUnavailable();
        if (await InvalidPasswordAsync(request.Password) is { } invalid) return invalid;

        // Hiç doğrulanmamış adresler süresiz saklanmaz.
        var now = clock.GetUtcNow().UtcDateTime;
        var oldest = now - UnconfirmedLifetime;
        await db.Users.Where(u => u.IsCitizen && !u.EmailConfirmed && u.PrivacyNoticeReadAt < oldest)
            .ExecuteDeleteAsync();

        var address = request.Email.Trim();
        var user = await users.FindByEmailAsync(address);
        if (user is not null && (!user.IsCitizen || user.EmailConfirmed))
        {
            // Yeni kayıtla aynı süreyi alsın.
            users.PasswordHasher.HashPassword(user, request.Password);
            if (await codes.CreateAsync(user, AccountCodePurpose.AccountExists) is not null)
                email.Send(CitizenEmails.AccountExists(user.Email!));
            return Accepted();
        }

        IdentityResult result;
        if (user is null)
        {
            user = new AppUser
            {
                UserName = address,
                Email = address,
                FullName = request.FullName.Trim(),
                IsCitizen = true,
                PrivacyNoticeReadAt = now,
            };
            result = await users.CreateAsync(user, request.Password);
        }
        else
        {
            user.FullName = request.FullName.Trim();
            user.PrivacyNoticeReadAt = now;
            user.PasswordHash = users.PasswordHasher.HashPassword(user, request.Password);
            user.LockoutEnd = null;
            user.AccessFailedCount = 0;
            result = await users.UpdateSecurityStampAsync(user);
        }

        if (!result.Succeeded) return Invalid(result);
        await SendCodeAsync(user, AccountCodePurpose.ConfirmEmail);
        return Accepted();
    }

    [AllowAnonymous]
    [EnableRateLimiting(RateLimit)]
    [HttpPost("resend-code")]
    public async Task<IActionResult> ResendCode(EmailRequest request)
    {
        if (!email.IsAvailable) return EmailUnavailable();
        if (await FindAsync(request.Email) is { EmailConfirmed: false } user)
            await SendCodeAsync(user, AccountCodePurpose.ConfirmEmail);
        return Accepted();
    }

    /// <summary>E-postayı doğrular ve oturum açar.</summary>
    [AllowAnonymous]
    [EnableRateLimiting(RateLimit)]
    [HttpPost("confirm-email")]
    public async Task<ActionResult<CitizenSession>> ConfirmEmail(ConfirmEmailRequest request)
    {
        var user = await FindAsync(request.Email);
        if (!await HasPasswordAsync(user, request.Password) ||
            !await codes.RedeemAsync(user!, AccountCodePurpose.ConfirmEmail, request.Code))
        {
            return InvalidCode();
        }

        user!.EmailConfirmed = true;
        var result = await users.UpdateAsync(user);
        return result.Succeeded ? await StartSessionAsync(user) : Invalid(result);
    }

    /// <summary>E-posta doğrulanmamışsa 403 döner ve yeni kod gönderir.</summary>
    [AllowAnonymous]
    [EnableRateLimiting(RateLimit)]
    [HttpPost("login")]
    public async Task<ActionResult<CitizenSession>> Login(CitizenLoginRequest request)
    {
        var user = await FindAsync(request.Email);
        if (!await HasPasswordAsync(user, request.Password))
        {
            return Problem("E-posta veya şifre hatalı ya da hesap geçici olarak kilitli.",
                statusCode: StatusCodes.Status401Unauthorized);
        }

        if (user!.EmailConfirmed) return await StartSessionAsync(user);
        if (!email.IsAvailable) return EmailUnavailable();
        await SendCodeAsync(user, AccountCodePurpose.ConfirmEmail);
        return Problem("E-postanıza gönderdiğimiz kodla hesabınızı doğrulayın.",
            statusCode: StatusCodes.Status403Forbidden);
    }

    [AllowAnonymous]
    [HttpPost("refresh")]
    public async Task<ActionResult<CitizenSession>> Refresh(CitizenTokenRequest request)
    {
        var issued = await tokens.RefreshAsync(request.RefreshToken, isCitizen: true);
        return issued is null
            ? Problem("Oturumunuz sona erdi. Lütfen yeniden giriş yapın.",
                statusCode: StatusCodes.Status401Unauthorized)
            : Respond(issued);
    }

    [AllowAnonymous]
    [HttpPost("logout")]
    public async Task<IActionResult> Logout(CitizenTokenRequest request)
    {
        await tokens.EndSessionAsync(request.RefreshToken);
        return NoContent();
    }

    [AllowAnonymous]
    [EnableRateLimiting(RateLimit)]
    [HttpPost("forgot-password")]
    public async Task<IActionResult> ForgotPassword(EmailRequest request)
    {
        if (!email.IsAvailable) return EmailUnavailable();
        if (await FindAsync(request.Email) is { } user)
            await SendCodeAsync(user, AccountCodePurpose.ResetPassword);
        return Accepted();
    }

    /// <summary>Yeni şifreyi kaydeder, açık oturumları kapatır ve bu cihazda oturum açar.</summary>
    [AllowAnonymous]
    [EnableRateLimiting(RateLimit)]
    [HttpPost("reset-password")]
    public async Task<ActionResult<CitizenSession>> ResetPassword(ResetPasswordRequest request)
    {
        // Şifre uygun değilse kod boşa harcanmasın.
        if (await InvalidPasswordAsync(request.NewPassword) is { } invalid) return invalid;
        var user = await FindAsync(request.Email);
        if (user is null || !await codes.RedeemAsync(user, AccountCodePurpose.ResetPassword, request.Code))
            return InvalidCode();

        user.PasswordHash = users.PasswordHasher.HashPassword(user, request.NewPassword);
        user.EmailConfirmed = true; // Kod bu adrese geldi.
        user.LockoutEnd = null;
        user.AccessFailedCount = 0;
        var result = await users.UpdateSecurityStampAsync(user);
        return result.Succeeded ? await StartSessionAsync(user) : Invalid(result);
    }

    [HttpPut("me")]
    public async Task<ActionResult<CitizenProfile>> UpdateProfile(UpdateProfileRequest request)
    {
        var user = await CurrentAsync();
        user.FullName = request.FullName.Trim();
        var result = await users.UpdateAsync(user);
        return result.Succeeded ? new CitizenProfile(user.Email!, user.FullName) : Invalid(result);
    }

    /// <summary>Diğer cihazlardaki oturumları kapatır ve bu cihaz için yeni oturum açar.</summary>
    [EnableRateLimiting(RateLimit)]
    [HttpPost("change-password")]
    public async Task<ActionResult<CitizenSession>> ChangePassword(CitizenChangePasswordRequest request)
    {
        var user = await CurrentAsync();
        var result = await users.ChangePasswordAsync(user, request.CurrentPassword, request.NewPassword);
        return result.Succeeded ? await StartSessionAsync(user) : Invalid(result);
    }

    /// <summary>
    /// Hesabı kalıcı olarak siler. Gönderilmiş talepler belediye kaydı olduğundan
    /// hesapla bağı koparılarak kalır.
    /// </summary>
    [EnableRateLimiting(RateLimit)]
    [HttpPost("delete-account")]
    public async Task<IActionResult> DeleteAccount(DeleteAccountRequest request)
    {
        var user = await CurrentAsync();
        if (!await HasPasswordAsync(user, request.Password))
        {
            // 401 değil: istemci bunu oturumun bittiği şeklinde yorumlar.
            return Problem("Şifre hatalı.", statusCode: StatusCodes.Status400BadRequest);
        }

        var result = await users.DeleteAsync(user);
        return result.Succeeded ? NoContent() : Invalid(result);
    }

    private async Task<AppUser> CurrentAsync() =>
        (await users.FindByIdAsync(User.FindFirst(JwtRegisteredClaimNames.Sub)!.Value))!;

    private async Task<AppUser?> FindAsync(string address) =>
        await users.FindByEmailAsync(address.Trim()) is { IsCitizen: true, IsActive: true } user ? user : null;

    /// <summary>Hatalı denemeler hesabı kilitler; hesap yoksa da aynı süreyi alır.</summary>
    private async Task<bool> HasPasswordAsync(AppUser? user, string password)
    {
        if (user is not null)
            return (await signIn.CheckPasswordSignInAsync(user, password, lockoutOnFailure: true)).Succeeded;
        users.PasswordHasher.HashPassword(new AppUser { FullName = "" }, password);
        return false;
    }

    private async Task SendCodeAsync(AppUser user, AccountCodePurpose purpose)
    {
        if (await codes.CreateAsync(user, purpose) is { } code)
            email.Send(CitizenEmails.Code(user.Email!, purpose, code));
    }

    private async Task<CitizenSession> StartSessionAsync(AppUser user) =>
        Respond(await tokens.StartSessionAsync(user));

    private CitizenSession Respond(IssuedTokens issued)
    {
        Response.Headers.CacheControl = "no-store";
        return new CitizenSession(issued.AccessToken, issued.RefreshToken,
            new CitizenProfile(issued.User.Email, issued.User.FullName));
    }

    private async Task<ActionResult?> InvalidPasswordAsync(string password)
    {
        var candidate = new AppUser { FullName = "" };
        foreach (var validator in users.PasswordValidators)
        {
            var result = await validator.ValidateAsync(users, candidate, password);
            if (!result.Succeeded) return Invalid(result);
        }

        return null;
    }

    private ActionResult Invalid(IdentityResult result)
    {
        ModelState.AddIdentityErrors(result);
        return ValidationProblem(ModelState);
    }

    private ObjectResult InvalidCode() => Problem(
        "Kod hatalı veya süresi dolmuş. Yeni kod isteyebilirsiniz.",
        statusCode: StatusCodes.Status400BadRequest);

    private ObjectResult EmailUnavailable() => Problem(
        "Şu anda e-posta gönderilemiyor. Lütfen daha sonra tekrar deneyin.",
        statusCode: StatusCodes.Status503ServiceUnavailable);
}
