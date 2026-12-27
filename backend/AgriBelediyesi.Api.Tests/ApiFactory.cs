using System.Collections.Concurrent;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Email;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace AgriBelediyesi.Api.Tests;

/// <summary>API'yi LocalDB'de geçici bir veritabanıyla çalıştırır, sonunda siler.</summary>
public class ApiFactory : WebApplicationFactory<Program>, IAsyncLifetime
{
    public const string AdminEmail = "yonetici@agri.test";
    public const string Password = "Test-Sifre-123";

    private readonly string _database = $"AgriBelediyesi_Test_{Guid.NewGuid():N}";

    public string UploadsPath { get; } = Path.Combine(Path.GetTempPath(), $"agri-test-{Guid.NewGuid():N}");

    public string PrivateUploadsPath => $"{UploadsPath}-ozel";

    public FakeEmailSender Emails { get; } = new();

    protected virtual int LoginPerMinute => 1000;
    protected virtual int RequestsPerMinute => 1000;

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        builder.UseEnvironment("Testing");
        builder.UseSetting("ConnectionStrings:Default",
            $@"Server=(localdb)\MSSQLLocalDB;Database={_database};Trusted_Connection=True");
        builder.UseSetting("Uploads:Path", UploadsPath);
        builder.UseSetting("Jwt:Key", "yalnizca-testlerde-kullanilan-imza-anahtari");
        builder.UseSetting("Admin:Email", AdminEmail);
        builder.UseSetting("Admin:Password", Password);
        builder.UseSetting("RateLimit:LoginPerMinute", LoginPerMinute.ToString());
        builder.UseSetting("RateLimit:RequestsPerMinute", RequestsPerMinute.ToString());
        builder.UseSetting("RateLimit:TrackingPerMinute", RequestsPerMinute.ToString());
        builder.UseSetting("RateLimit:CitizenAccountPerMinute", LoginPerMinute.ToString());
        builder.ConfigureTestServices(services => services.AddSingleton<IEmailSender>(Emails));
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

    /// <summary>Verilen rolde yeni bir kullanıcıyla giriş yapmış istemci.</summary>
    public async Task<HttpClient> SignInAsync(string? role)
    {
        var client = NewClient();
        var response = await client.PostAsJsonAsync("/api/auth/login",
            new LoginRequest(await CreateUserAsync(role: role), Password));
        var auth = await response.Content.ReadFromJsonAsync<AuthResponse>();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", auth!.AccessToken);
        return client;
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
        Directory.Delete(UploadsPath, recursive: true);
        Directory.Delete(PrivateUploadsPath, recursive: true);
    }
}

/// <summary>Gönderilen iletileri bellekte tutar.</summary>
public class FakeEmailSender : IEmailSender
{
    public ConcurrentQueue<EmailMessage> Sent { get; } = new();
    public bool IsAvailable { get; set; } = true;
    public void Send(EmailMessage message) => Sent.Enqueue(message);
}

public class StrictLoginFactory : ApiFactory
{
    protected override int LoginPerMinute => 2;
    protected override int RequestsPerMinute => 2;
}
