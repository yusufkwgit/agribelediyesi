using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace AgriBelediyesi.Api.Tests;

/// <summary>API'yi LocalDB'de geçici bir veritabanıyla çalıştırır, sonunda siler.</summary>
public class ApiFactory : WebApplicationFactory<Program>, IAsyncLifetime
{
    public const string AdminEmail = "yonetici@agri.test";
    public const string Password = "Test-Sifre-123";

    private readonly string _database = $"AgriBelediyesi_Test_{Guid.NewGuid():N}";

    protected virtual int LoginPerMinute => 1000;

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        builder.UseEnvironment("Testing");
        builder.UseSetting("ConnectionStrings:Default",
            $@"Server=(localdb)\MSSQLLocalDB;Database={_database};Trusted_Connection=True");
        builder.UseSetting("Jwt:Key", "yalnizca-testlerde-kullanilan-imza-anahtari");
        builder.UseSetting("Admin:Email", AdminEmail);
        builder.UseSetting("Admin:Password", Password);
        builder.UseSetting("RateLimit:LoginPerMinute", LoginPerMinute.ToString());
    }

    // Cookie'nin Secure olması nedeniyle https; cookie'ler testlerde elle taşınır.
    public HttpClient NewClient() => CreateClient(new WebApplicationFactoryClientOptions
    {
        BaseAddress = new Uri("https://localhost"),
        HandleCookies = false,
    });

    public async Task<string> CreateUserAsync(bool isActive = true, string? role = null)
    {
        using var scope = Services.CreateScope();
        var users = scope.ServiceProvider.GetRequiredService<UserManager<AppUser>>();
        var email = $"{Guid.NewGuid():N}@agri.test";
        var user = new AppUser { UserName = email, Email = email, FullName = "Test", IsActive = isActive };
        Assert.True((await users.CreateAsync(user, Password)).Succeeded);
        if (role is not null) Assert.True((await users.AddToRoleAsync(user, role)).Succeeded);
        return email;
    }

    public async Task WithDbAsync(Func<AppDbContext, Task> action)
    {
        using var scope = Services.CreateScope();
        await action(scope.ServiceProvider.GetRequiredService<AppDbContext>());
    }

    public Task InitializeAsync()
    {
        _ = Services;
        return Task.CompletedTask;
    }

    async Task IAsyncLifetime.DisposeAsync()
    {
        await WithDbAsync(db => db.Database.EnsureDeletedAsync());
        await base.DisposeAsync();
    }
}

public class StrictLoginFactory : ApiFactory
{
    protected override int LoginPerMinute => 2;
}
