using Microsoft.AspNetCore.Identity;

namespace AgriBelediyesi.Api.Data;

/// <summary>
/// Hiç yönetici yoksa <c>Admin:Email</c> ve <c>Admin:Password</c> ayarlarından
/// ilk yöneticiyi oluşturur. Ayarlar boşsa hiçbir şey yapmaz.
/// </summary>
public static class AdminSeeder
{
    public static async Task RunAsync(IServiceProvider services)
    {
        var config = services.GetRequiredService<IConfiguration>();
        var email = config["Admin:Email"];
        var password = config["Admin:Password"];
        if (string.IsNullOrWhiteSpace(email) || string.IsNullOrWhiteSpace(password)) return;

        var users = services.GetRequiredService<UserManager<AppUser>>();
        if ((await users.GetUsersInRoleAsync(AppRoles.Admin)).Count > 0) return;

        var admin = new AppUser { UserName = email, Email = email, FullName = "Sistem Yöneticisi" };
        await using var transaction =
            await services.GetRequiredService<AppDbContext>().Database.BeginTransactionAsync();
        Ensure(await users.CreateAsync(admin, password));
        Ensure(await users.AddToRoleAsync(admin, AppRoles.Admin));
        await transaction.CommitAsync();
    }

    private static void Ensure(IdentityResult result)
    {
        if (!result.Succeeded)
        {
            throw new InvalidOperationException("İlk yönetici oluşturulamadı: " +
                string.Join(" ", result.Errors.Select(e => e.Description)));
        }
    }
}
