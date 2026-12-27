using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.JsonWebTokens;
using Microsoft.IdentityModel.Tokens;

namespace AgriBelediyesi.Api.Features.Auth;

public record IssuedTokens(
    string AccessToken,
    DateTime AccessTokenExpiresAt,
    string RefreshToken,
    DateTime RefreshTokenExpiresAt,
    UserResponse User);

public class TokenService(
    AppDbContext db,
    UserManager<AppUser> users,
    IOptions<JwtOptions> options,
    TimeProvider clock)
{
    private readonly JwtOptions _options = options.Value;

    private DateTime Now => clock.GetUtcNow().UtcDateTime;

    public Task<IssuedTokens> StartSessionAsync(AppUser user) => IssueAsync(user, Guid.NewGuid());

    /// <summary>
    /// Token'ı yenisiyle değiştirir. Daha önce kullanılmış bir token gelirse çalınmış
    /// sayılır ve o oturumun tamamı kapatılır. Geçersizse <c>null</c> döner.
    /// </summary>
    public async Task<IssuedTokens?> RefreshAsync(string rawToken, bool isCitizen = false)
    {
        var hash = Hash(rawToken);
        var token = await db.RefreshTokens.AsNoTracking()
            .Include(t => t.User)
            .SingleOrDefaultAsync(t => t.TokenHash == hash);
        // Vatandaş token'ı panel ucunda, personelinki vatandaş ucunda geçmez.
        if (token is null || token.User!.IsCitizen != isCitizen) return null;

        await using var transaction = await db.Database.BeginTransactionAsync();

        // Koşullu güncelleme, aynı token'la gelen eşzamanlı isteklerden yalnızca birini geçirir.
        var now = Now;
        var claimed = await db.RefreshTokens
            .Where(t => t.Id == token.Id && t.RevokedAt == null)
            .ExecuteUpdateAsync(s => s.SetProperty(t => t.RevokedAt, now));

        if (claimed == 0 || token.ExpiresAt <= now || !token.User.IsActive ||
            token.Stamp != SessionStamp.Of(token.User))
        {
            await RevokeSessionAsync(token.SessionId);
            await transaction.CommitAsync();
            return null;
        }

        var issued = await IssueAsync(token.User, token.SessionId);
        await transaction.CommitAsync();
        return issued;
    }

    public async Task EndSessionAsync(string rawToken)
    {
        var hash = Hash(rawToken);
        var token = await db.RefreshTokens.AsNoTracking()
            .SingleOrDefaultAsync(t => t.TokenHash == hash);
        if (token is not null) await RevokeSessionAsync(token.SessionId);
    }

    private Task<int> RevokeSessionAsync(Guid sessionId)
    {
        var now = Now;
        return db.RefreshTokens
            .Where(t => t.SessionId == sessionId && t.RevokedAt == null)
            .ExecuteUpdateAsync(s => s.SetProperty(t => t.RevokedAt, now));
    }

    private async Task<IssuedTokens> IssueAsync(AppUser user, Guid sessionId)
    {
        var now = Now;
        var roles = (await users.GetRolesAsync(user)).ToList();

        var raw = Base64UrlEncoder.Encode(RandomNumberGenerator.GetBytes(32));
        var refreshExpiresAt = now.AddDays(_options.RefreshTokenDays);
        db.RefreshTokens.Add(new RefreshToken
        {
            SessionId = sessionId,
            UserId = user.Id,
            TokenHash = Hash(raw),
            Stamp = SessionStamp.Of(user),
            CreatedAt = now,
            ExpiresAt = refreshExpiresAt,
        });
        await db.SaveChangesAsync();

        var accessExpiresAt = now.AddMinutes(_options.AccessTokenMinutes);
        List<Claim> claims =
        [
            new(JwtRegisteredClaimNames.Sub, user.Id),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString()),
            new(JwtRegisteredClaimNames.Name, user.FullName),
            new(AppClaims.Stamp, SessionStamp.Of(user)),
            .. roles.Select(role => new Claim("role", role)),
        ];
        if (user.MustChangePassword) claims.Add(new Claim(AppClaims.MustChangePassword, "true"));
        if (user.IsCitizen) claims.Add(new Claim(AppClaims.Citizen, "true"));
        var accessToken = new JsonWebTokenHandler().CreateToken(new SecurityTokenDescriptor
        {
            Issuer = _options.Issuer,
            Audience = _options.Audience,
            Subject = new ClaimsIdentity(claims),
            IssuedAt = now,
            NotBefore = now,
            Expires = accessExpiresAt,
            SigningCredentials = new SigningCredentials(
                new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_options.Key)),
                SecurityAlgorithms.HmacSha256),
        });

        return new IssuedTokens(accessToken, accessExpiresAt, raw, refreshExpiresAt,
            new UserResponse(user.Id, user.Email!, user.FullName, roles, user.MustChangePassword));
    }

    private static string Hash(string raw) =>
        Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(raw)));
}
