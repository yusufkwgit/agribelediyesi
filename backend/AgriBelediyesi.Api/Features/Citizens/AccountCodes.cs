using System.Security.Cryptography;
using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Citizens;

/// <summary>
/// E-postayla giden 6 haneli kodlar. Kısa olduklarından her kod en fazla
/// <see cref="MaxAttempts"/> kez denenir ve hesap başına saatlik kod sayısı sınırlıdır.
/// </summary>
public class AccountCodes(AppDbContext db, IPasswordHasher<AppUser> hasher, TimeProvider clock)
{
    public const int LifetimeMinutes = 10;
    private const int MaxAttempts = 5;
    private const int MaxPerHour = 5;
    private static readonly TimeSpan Cooldown = TimeSpan.FromMinutes(1);

    private DateTime Now => clock.GetUtcNow().UtcDateTime;

    /// <summary>
    /// Yeni kod üretir, önceki kod geçersiz olur. Gönderim sınırı aşıldıysa
    /// <c>null</c> döner ve önceki kod geçerli kalır.
    /// </summary>
    public async Task<string?> CreateAsync(AppUser user, AccountCodePurpose purpose)
    {
        var now = Now;
        var hourAgo = now.AddHours(-1);
        await db.AccountCodes.Where(c => c.UserId == user.Id && c.CreatedAt < hourAgo).ExecuteDeleteAsync();
        var sent = await db.AccountCodes.Where(c => c.UserId == user.Id && c.Purpose == purpose)
            .Select(c => c.CreatedAt).ToListAsync();
        if (sent.Count >= MaxPerHour || sent.Any(createdAt => createdAt > now - Cooldown)) return null;

        var code = RandomNumberGenerator.GetInt32(1_000_000).ToString("D6");
        db.AccountCodes.Add(new AccountCode
        {
            UserId = user.Id,
            Purpose = purpose,
            CodeHash = hasher.HashPassword(user, code),
            CreatedAt = now,
            ExpiresAt = now.AddMinutes(LifetimeMinutes),
        });
        await db.SaveChangesAsync();
        return code;
    }

    /// <summary>Kod doğruysa kullanılmış sayar. Eşzamanlı denemeler sınırı aşamaz.</summary>
    public async Task<bool> RedeemAsync(AppUser user, AccountCodePurpose purpose, string code)
    {
        var now = Now;
        var latest = await db.AccountCodes.AsNoTracking()
            .Where(c => c.UserId == user.Id && c.Purpose == purpose)
            .OrderByDescending(c => c.CreatedAt).FirstOrDefaultAsync();
        if (latest is null) return false;

        var usable = db.AccountCodes.Where(c => c.Id == latest.Id && c.UsedAt == null && c.ExpiresAt > now);
        var counted = await usable.Where(c => c.Attempts < MaxAttempts)
            .ExecuteUpdateAsync(s => s.SetProperty(c => c.Attempts, c => c.Attempts + 1));
        if (counted == 0 ||
            hasher.VerifyHashedPassword(user, latest.CodeHash, code.Trim()) == PasswordVerificationResult.Failed)
        {
            return false;
        }

        return await usable.ExecuteUpdateAsync(s => s.SetProperty(c => c.UsedAt, now)) == 1;
    }
}
