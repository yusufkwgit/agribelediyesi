using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.JsonWebTokens;

namespace AgriBelediyesi.Api.Features.Users;

/// <summary>
/// Panel kullanıcıları; vatandaş hesapları burada görünmez. Kullanıcı silinmez, pasife alınır. Yönetici kendi yetkisini
/// ve durumunu değiştiremez; böylece sistemde her zaman bir yönetici kalır.
/// </summary>
[ApiController]
[Authorize(AppPolicies.ManageUsers)]
[Route("api/admin/users")]
public class AdminUsersController(AppDbContext db, UserManager<AppUser> users) : ControllerBase
{
    [HttpGet]
    public async Task<IReadOnlyList<AdminUser>> List(CancellationToken ct)
    {
        var roles = (await (
            from link in db.UserRoles
            join role in db.Roles on link.RoleId equals role.Id
            select new { link.UserId, role.Name }).ToListAsync(ct)).ToLookup(r => r.UserId, r => r.Name!);
        var all = await db.Users.AsNoTracking().Where(u => !u.IsCitizen).OrderBy(u => u.FullName).ToListAsync(ct);
        return all.Select(u => ToResponse(u, roles[u.Id])).ToList();
    }

    [HttpGet("{id}")]
    public async Task<ActionResult<AdminUser>> Get(string id)
    {
        var user = await FindAsync(id);
        return user is null ? NotFound() : ToResponse(user, await users.GetRolesAsync(user));
    }

    [HttpPost]
    public async Task<ActionResult<UserWithPassword>> Create(SaveUserRequest request)
    {
        var email = request.Email.Trim();
        var password = TemporaryPassword.Create();
        var user = new AppUser
        {
            UserName = email,
            Email = email,
            FullName = request.FullName.Trim(),
            IsActive = request.IsActive,
            MustChangePassword = true,
        };

        await using var transaction = await db.Database.BeginTransactionAsync();
        // Başkasının bu adresle açıp doğrulamadığı vatandaş kaydı personeli engellemesin.
        if (await users.FindByEmailAsync(email) is { IsCitizen: true, EmailConfirmed: false } unconfirmed)
            await users.DeleteAsync(unconfirmed);
        var result = await users.CreateAsync(user, password);
        if (result.Succeeded) result = await users.AddToRolesAsync(user, request.Roles.Distinct());
        if (!result.Succeeded) return Invalid(result);
        await transaction.CommitAsync();

        return CreatedAtAction(nameof(Get), new { id = user.Id },
            new UserWithPassword(ToResponse(user, request.Roles.Distinct()), password));
    }

    [HttpPut("{id}")]
    public async Task<ActionResult<AdminUser>> Update(string id, SaveUserRequest request)
    {
        var user = await FindAsync(id);
        if (user is null) return NotFound();

        var oldRoles = await users.GetRolesAsync(user);
        var rolesChanged = !oldRoles.ToHashSet().SetEquals(request.Roles);
        var accessChanged = rolesChanged || user.IsActive != request.IsActive;
        if (accessChanged && IsSelf(id))
        {
            return Problem("Kendi yetkinizi veya durumunuzu değiştiremezsiniz.",
                statusCode: StatusCodes.Status400BadRequest);
        }

        await using var transaction = await db.Database.BeginTransactionAsync();
        user.FullName = request.FullName.Trim();
        user.Email = user.UserName = request.Email.Trim();
        user.IsActive = request.IsActive;
        var result = await users.UpdateAsync(user);
        if (result.Succeeded && rolesChanged)
        {
            result = await users.RemoveFromRolesAsync(user, oldRoles.Except(request.Roles));
            if (result.Succeeded) result = await users.AddToRolesAsync(user, request.Roles.Except(oldRoles));
        }

        if (result.Succeeded && accessChanged) result = await users.UpdateSecurityStampAsync(user);
        if (!result.Succeeded) return Invalid(result);
        await transaction.CommitAsync();
        return ToResponse(user, request.Roles.Distinct());
    }

    /// <summary>Yeni geçici şifre verir, hesap kilidini açar ve açık oturumları kapatır.</summary>
    [HttpPost("{id}/reset-password")]
    public async Task<ActionResult<UserWithPassword>> ResetPassword(string id)
    {
        var user = await FindAsync(id);
        if (user is null) return NotFound();
        if (IsSelf(id))
        {
            return Problem("Kendi şifrenizi hesap menüsünden değiştirin.",
                statusCode: StatusCodes.Status400BadRequest);
        }

        var password = TemporaryPassword.Create();
        user.PasswordHash = users.PasswordHasher.HashPassword(user, password);
        user.MustChangePassword = true;
        user.LockoutEnd = null;
        user.AccessFailedCount = 0;
        var result = await users.UpdateSecurityStampAsync(user);
        return result.Succeeded
            ? new UserWithPassword(ToResponse(user, await users.GetRolesAsync(user)), password)
            : Invalid(result);
    }

    private async Task<AppUser?> FindAsync(string id) =>
        await users.FindByIdAsync(id) is { IsCitizen: false } user ? user : null;

    private bool IsSelf(string id) => User.FindFirst(JwtRegisteredClaimNames.Sub)!.Value == id;

    private ActionResult Invalid(IdentityResult result)
    {
        ModelState.AddIdentityErrors(result);
        return ValidationProblem(ModelState);
    }

    private static AdminUser ToResponse(AppUser user, IEnumerable<string> roles) => new(
        user.Id, user.Email!, user.FullName, roles.Order().ToList(), user.IsActive, user.MustChangePassword);
}
