using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.IdentityModel.JsonWebTokens;

namespace AgriBelediyesi.Api.Features.Auth;

[ApiController]
[Route("api/auth")]
public class AuthController(
    UserManager<AppUser> users,
    SignInManager<AppUser> signIn,
    TokenService tokens,
    AuditLogger audit) : ControllerBase
{
    public const string LoginRateLimit = "login";
    private const string RefreshCookie = "agri_refresh";

    [AllowAnonymous]
    [EnableRateLimiting(LoginRateLimit)]
    [HttpPost("login")]
    public async Task<ActionResult<AuthResponse>> Login(LoginRequest request)
    {
        var user = await users.FindByEmailAsync(request.Email);
        if (user is not { IsCitizen: false })
        {
            // Yanıt süresinden e-postanın kayıtlı olup olmadığı anlaşılmasın.
            users.PasswordHasher.HashPassword(new AppUser { FullName = "" }, request.Password);
            return InvalidLogin();
        }

        var result = await signIn.CheckPasswordSignInAsync(user, request.Password, lockoutOnFailure: true);
        if (!result.Succeeded || !user.IsActive)
        {
            audit.AddSignIn(user, AuditAction.SignInFailed,
                result.IsLockedOut ? "Hesap kilitli" : result.Succeeded ? "Hesap pasif" : "Şifre hatalı");
            await audit.SaveAsync();
            return InvalidLogin();
        }

        // Yeni oturumla birlikte kaydedilir.
        audit.AddSignIn(user, AuditAction.SignedIn);
        return Respond(await tokens.StartSessionAsync(user), request.UseCookie);
    }

    [AllowAnonymous]
    [HttpPost("refresh")]
    public async Task<ActionResult<AuthResponse>> Refresh(RefreshRequest request)
    {
        var (token, fromCookie) = ReadToken(request);
        var issued = token is null ? null : await tokens.RefreshAsync(token);
        if (issued is null)
        {
            if (fromCookie) DeleteCookie();
            return Problem("Oturumunuz sona erdi. Lütfen yeniden giriş yapın.",
                statusCode: StatusCodes.Status401Unauthorized);
        }

        return Respond(issued, fromCookie);
    }

    [AllowAnonymous]
    [HttpPost("logout")]
    public async Task<IActionResult> Logout(RefreshRequest request)
    {
        var (token, fromCookie) = ReadToken(request);
        if (token is not null) await tokens.EndSessionAsync(token);
        if (fromCookie) DeleteCookie();
        return NoContent();
    }

    [Authorize(AppPolicies.SignedIn)]
    [HttpGet("me")]
    public async Task<ActionResult<UserResponse>> Me()
    {
        var user = await users.FindByIdAsync(User.FindFirst(JwtRegisteredClaimNames.Sub)!.Value);
        if (user is null) return Unauthorized();
        return new UserResponse(user.Id, user.Email!, user.FullName,
            (await users.GetRolesAsync(user)).ToList(), user.MustChangePassword);
    }

    /// <summary>Diğer cihazlardaki oturumları kapatır ve bu cihaz için yeni oturum açar.</summary>
    [Authorize(AppPolicies.SignedIn)]
    [EnableRateLimiting(LoginRateLimit)]
    [HttpPost("change-password")]
    public async Task<ActionResult<AuthResponse>> ChangePassword(ChangePasswordRequest request)
    {
        var user = (await users.FindByIdAsync(User.FindFirst(JwtRegisteredClaimNames.Sub)!.Value))!;
        IdentityResult result;
        if (request.NewPassword == request.CurrentPassword)
        {
            result = IdentityResult.Failed(new IdentityError { Description = "Yeni şifre eskisinden farklı olmalıdır." });
        }
        else
        {
            // Şifreyle aynı anda kaydedilir; şifre değişmezse kaydedilmez.
            user.MustChangePassword = false;
            result = await users.ChangePasswordAsync(user, request.CurrentPassword, request.NewPassword);
        }

        if (!result.Succeeded)
        {
            // 401 değil: istemci bunu oturumun bittiği şeklinde yorumlar.
            ModelState.AddIdentityErrors(result);
            return ValidationProblem(ModelState);
        }

        // Yeni oturumla birlikte kaydedilir.
        audit.Add(AuditAction.PasswordChanged, AuditModule.Sessions);
        return Respond(await tokens.StartSessionAsync(user), request.UseCookie);
    }

    // Kilitli, pasif ve hatalı girişler dışarıdan ayırt edilemesin diye ortak yanıt.
    private ObjectResult InvalidLogin() => Problem(
        "E-posta veya şifre hatalı ya da hesap geçici olarak kilitli.",
        statusCode: StatusCodes.Status401Unauthorized);

    private (string? Token, bool FromCookie) ReadToken(RefreshRequest request) =>
        !string.IsNullOrEmpty(request.RefreshToken)
            ? (request.RefreshToken, false)
            : Request.Cookies.TryGetValue(RefreshCookie, out var cookie) ? (cookie, true) : (null, false);

    private AuthResponse Respond(IssuedTokens issued, bool useCookie)
    {
        if (useCookie)
        {
            Response.Cookies.Append(RefreshCookie, issued.RefreshToken,
                CookieOptions(issued.RefreshTokenExpiresAt));
        }

        Response.Headers.CacheControl = "no-store";
        return new AuthResponse(issued.AccessToken, issued.AccessTokenExpiresAt,
            useCookie ? null : issued.RefreshToken, issued.User);
    }

    private void DeleteCookie() => Response.Cookies.Delete(RefreshCookie, CookieOptions(null));

    private static CookieOptions CookieOptions(DateTime? expires) => new()
    {
        HttpOnly = true,
        Secure = true,
        SameSite = SameSiteMode.Strict,
        Path = "/api/auth",
        Expires = expires,
    };
}
