using AgriBelediyesi.Api.Data;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.JsonWebTokens;

namespace AgriBelediyesi.Api.Features.AuditLogs;

/// <summary>
/// Personel işlemlerini kaydeder. Kayıt, çağıranın <c>SaveChangesAsync</c> çağrısıyla
/// değişiklikle birlikte yazılır; biri olmadan diğeri kalmaz. Paneldeki her yeni yazma
/// ucu buraya da bildirmelidir.
/// </summary>
public class AuditLogger(AppDbContext db, IHttpContextAccessor http, TimeProvider clock)
{
    private const int MaxDetailLength = 500;

    /// <summary>Sayfa yenileme ve fotoğraf isteği aynı görüntülemeyi tekrar yazmasın.</summary>
    private static readonly TimeSpan ViewWindow = TimeSpan.FromMinutes(10);

    private DateTime Now => clock.GetUtcNow().UtcDateTime;

    /// <summary>İşlemi giriş yapmış kullanıcının adına ekler.</summary>
    public void Add(
        AuditAction action, AuditModule module, object? targetId = null, string? targetName = null,
        string? detail = null)
    {
        var user = http.HttpContext!.User;
        Add(user.FindFirst(JwtRegisteredClaimNames.Sub)!.Value, user.Identity!.Name!,
            action, module, targetId, targetName, detail);
    }

    /// <summary>Henüz oturumu olmayan kullanıcının giriş denemesini ekler.</summary>
    public void AddSignIn(AppUser user, AuditAction action, string? detail = null) =>
        Add(user.Id, user.FullName, action, AuditModule.Sessions, null, null, detail);

    public void AddCreated(AuditModule module, object id, string name, bool isPublished) =>
        Add(AuditAction.Created, module, id, name, isPublished ? "Doğrudan yayımlandı" : null);

    public void AddUpdated(AuditModule module, object id, string name, bool wasPublished, bool isPublished) =>
        Add((wasPublished, isPublished) switch
        {
            (false, true) => AuditAction.Published,
            (true, false) => AuditAction.Unpublished,
            _ => AuditAction.Updated,
        }, module, id, name);

    /// <summary>Vatandaşın bilgilerinin görüntülendiğini hemen yazar.</summary>
    public async Task SaveViewAsync(CitizenRequest request)
    {
        var userId = http.HttpContext!.User.FindFirst(JwtRegisteredClaimNames.Sub)!.Value;
        var targetId = request.Id.ToString();
        var since = Now - ViewWindow;
        if (await db.AuditLogs.AnyAsync(a => a.UserId == userId && a.CreatedAt > since &&
                a.Action == AuditAction.Viewed && a.TargetId == targetId)) return;
        Add(AuditAction.Viewed, AuditModule.Requests, request.Id, request.TrackingCode);
        await SaveAsync();
    }

    public Task SaveAsync() => db.SaveChangesAsync();

    private void Add(string userId, string userName, AuditAction action, AuditModule module, object? targetId,
        string? targetName, string? detail) => db.AuditLogs.Add(new AuditLog
    {
        CreatedAt = Now,
        UserId = userId,
        UserName = userName,
        Module = module,
        Action = action,
        TargetId = targetId?.ToString(),
        TargetName = targetName,
        Detail = detail?.Length > MaxDetailLength ? detail[..(MaxDetailLength - 1)] + "…" : detail,
    });
}
