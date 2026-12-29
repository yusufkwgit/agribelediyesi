using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Net.Sockets;
using System.Text.Json;
using System.Text.RegularExpressions;
using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Citizens;
using AgriBelediyesi.Api.Features.Email;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.FileProviders;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;

namespace AgriBelediyesi.Api.Tests;

public class CitizenTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string Url = "/api/citizen";
    private const string Password = "Vatandas-Sifre-1";
    private const string NewPassword = "Vatandas-Sifre-2";
    private readonly HttpClient _public = factory.NewClient();

    private static string NewEmail() => $"{Guid.NewGuid():N}@vatandas.test";

    private Task<HttpResponseMessage> Post(string path, object body) => _public.PostAsJsonAsync($"{Url}/{path}", body);

    private Task<HttpResponseMessage> Register(string email, string password = Password) =>
        Post("register", new { fullName = " Ali Veli ", email, password, privacyNoticeRead = true });

    private Task<HttpResponseMessage> Login(string email, string password = Password) =>
        Post("login", new { email, password });

    private Task<HttpResponseMessage> Confirm(string email, string code, string password = Password) =>
        Post("confirm-email", new { email, code, password });

    private List<EmailMessage> SentTo(string email) => factory.Emails.Sent.Where(m => m.To == email).ToList();

    private string LastCode(string email) => Regex.Match(SentTo(email).Last().Body, @"\b\d{6}\b").Value;

    private static string WrongCode(string code) => code == "000000" ? "111111" : "000000";

    private static async Task<CitizenSession> Session(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return (await response.Content.ReadFromJsonAsync<CitizenSession>())!;
    }

    private HttpClient ClientFor(CitizenSession session)
    {
        var client = factory.NewClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", session.AccessToken);
        return client;
    }

    private async Task<(string Email, CitizenSession Session, HttpClient Client)> NewCitizen()
    {
        var email = NewEmail();
        Assert.Equal(HttpStatusCode.Accepted, (await Register(email)).StatusCode);
        var session = await Session(await Confirm(email, LastCode(email)));
        return (email, session, ClientFor(session));
    }

    /// <summary>Kodları eskitir; bekleme süresi dolmuş gibi olur.</summary>
    private Task AgeCodes(string email, int minutes) => factory.WithDbAsync(async db =>
    {
        var id = await db.Users.Where(u => u.Email == email).Select(u => u.Id).SingleAsync();
        await db.AccountCodes.Where(c => c.UserId == id).ExecuteUpdateAsync(s => s
            .SetProperty(c => c.CreatedAt, c => c.CreatedAt.AddMinutes(-minutes))
            .SetProperty(c => c.ExpiresAt, c => c.ExpiresAt.AddMinutes(-minutes)));
    });

    [Fact]
    public async Task Citizen_registers_confirms_and_logs_in()
    {
        var email = NewEmail();
        Assert.Equal(HttpStatusCode.Accepted, (await Register(email)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await Login(email)).StatusCode);
        var code = LastCode(email);
        Assert.Equal(HttpStatusCode.BadRequest, (await Confirm(email, WrongCode(code))).StatusCode);

        var session = await Session(await Confirm(email.ToUpperInvariant(), $" {code} "));
        Assert.Equal(new CitizenProfile(email, "Ali Veli"), session.User);
        Assert.Equal(HttpStatusCode.BadRequest, (await Confirm(email, code)).StatusCode);

        await Session(await Login(email));
        var renewed = await Session(await Post("refresh", new { refreshToken = session.RefreshToken }));
        Assert.Equal(HttpStatusCode.NoContent,
            (await Post("logout", new { refreshToken = renewed.RefreshToken })).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized,
            (await Post("refresh", new { refreshToken = renewed.RefreshToken })).StatusCode);
    }

    [Fact]
    public async Task Invalid_registrations_are_rejected()
    {
        object[] invalid =
        [
            new { fullName = "", email = NewEmail(), password = Password, privacyNoticeRead = true },
            new { fullName = "Ali", email = "eposta", password = Password, privacyNoticeRead = true },
            new { fullName = "Ali", email = NewEmail(), password = "kisa", privacyNoticeRead = true },
            new { fullName = "Ali", email = NewEmail(), password = Password, privacyNoticeRead = false },
        ];
        foreach (var body in invalid) Assert.Equal(HttpStatusCode.BadRequest, (await Post("register", body)).StatusCode);
    }

    [Fact]
    public async Task Responses_do_not_reveal_registered_addresses()
    {
        var (email, _, _) = await NewCitizen();
        var staff = await factory.CreateUserAsync(role: AppRoles.Admin);
        foreach (var existing in new[] { email, staff })
        {
            Assert.Equal(HttpStatusCode.Accepted, (await Register(existing, NewPassword)).StatusCode);
            Assert.DoesNotMatch(@"\d{6}", SentTo(existing).Last().Body);
        }

        await Session(await Login(email)); // Eski şifre geçerliliğini korur.
        var unknown = NewEmail();
        foreach (var address in new[] { unknown, staff })
        {
            Assert.Equal(HttpStatusCode.Accepted, (await Post("forgot-password", new { email = address })).StatusCode);
            Assert.Equal(HttpStatusCode.Accepted, (await Post("resend-code", new { email = address })).StatusCode);
        }

        Assert.Empty(SentTo(unknown));
        Assert.Single(SentTo(staff));
    }

    [Fact]
    public async Task Code_expires_and_allows_only_five_attempts()
    {
        var email = NewEmail();
        await Register(email);
        var code = LastCode(email);
        await AgeCodes(email, 11);
        Assert.Equal(HttpStatusCode.BadRequest, (await Confirm(email, code)).StatusCode);

        await Post("resend-code", new { email });
        code = LastCode(email);
        for (var i = 0; i < 5; i++) await Confirm(email, WrongCode(code));
        Assert.Equal(HttpStatusCode.BadRequest, (await Confirm(email, code)).StatusCode);
    }

    [Fact]
    public async Task Code_emails_are_limited_per_account()
    {
        var email = NewEmail();
        await Register(email);
        await Post("resend-code", new { email });
        Assert.Single(SentTo(email));
        for (var i = 0; i < 6; i++)
        {
            await AgeCodes(email, 2);
            await Post("resend-code", new { email });
        }

        Assert.Equal(5, SentTo(email).Count);
    }

    [Fact]
    public async Task Someone_elses_registration_cannot_be_confirmed_unknowingly()
    {
        var email = NewEmail();
        await Register(email);
        var code = LastCode(email);
        await Register(email, "Saldirgan-Sifre-1");
        Assert.Equal(HttpStatusCode.BadRequest, (await Confirm(email, code)).StatusCode);
    }

    [Fact]
    public async Task Forgotten_password_is_reset_and_closes_sessions()
    {
        var (email, session, client) = await NewCitizen();
        for (var i = 0; i < 5; i++) await Login(email, "yanlis");
        Assert.Equal(HttpStatusCode.Unauthorized, (await Login(email)).StatusCode);

        await Post("forgot-password", new { email });
        var code = LastCode(email);
        Assert.Equal(HttpStatusCode.BadRequest,
            (await Post("reset-password", new { email, code, newPassword = "kisa" })).StatusCode);
        await Session(await Post("reset-password", new { email, code, newPassword = NewPassword }));

        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync($"{Url}/requests")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized,
            (await Post("refresh", new { refreshToken = session.RefreshToken })).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Login(email)).StatusCode);
        await Session(await Login(email, NewPassword));
    }

    [Fact]
    public async Task Profile_and_password_can_be_changed()
    {
        var (email, _, client) = await NewCitizen();
        var profile = await (await client.PutAsJsonAsync($"{Url}/me", new { fullName = "Ayşe" }))
            .Content.ReadFromJsonAsync<CitizenProfile>();
        Assert.Equal("Ayşe", profile!.FullName);

        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync($"{Url}/change-password",
            new { currentPassword = "yanlis", newPassword = NewPassword })).StatusCode);
        var renewed = await Session(await client.PostAsJsonAsync($"{Url}/change-password",
            new { currentPassword = Password, newPassword = NewPassword }));
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync($"{Url}/requests")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await ClientFor(renewed).GetAsync($"{Url}/requests")).StatusCode);
        await Session(await Login(email, NewPassword));
    }

    [Fact]
    public async Task Staff_and_citizen_accounts_are_separate()
    {
        var (email, session, citizen) = await NewCitizen();
        Assert.Equal(HttpStatusCode.Unauthorized,
            (await _public.PostAsJsonAsync("/api/auth/login", new LoginRequest(email, Password))).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized,
            (await _public.PostAsJsonAsync("/api/auth/refresh", new RefreshRequest(session.RefreshToken))).StatusCode);
        foreach (var path in new[] { "users", "news", "requests", "application-guides" })
            Assert.Equal(HttpStatusCode.Forbidden, (await citizen.GetAsync($"/api/admin/{path}")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await citizen.GetAsync("/api/auth/me")).StatusCode);
        // Panel ucundaki deneme vatandaşın oturumunu kapatmaz.
        await Session(await Post("refresh", new { refreshToken = session.RefreshToken }));

        var staffEmail = await factory.CreateUserAsync(role: AppRoles.Admin);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Login(staffEmail, ApiFactory.Password)).StatusCode);
        var admin = await factory.SignInAsync(AppRoles.Admin);
        Assert.Equal(HttpStatusCode.Forbidden, (await admin.GetAsync($"{Url}/requests")).StatusCode);

        var users = await admin.GetStringAsync("/api/admin/users");
        Assert.Contains(staffEmail, users);
        Assert.DoesNotContain(email, users);
        string? id = null;
        await factory.WithDbAsync(async db => id = (await db.Users.SingleAsync(u => u.Email == email)).Id);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.GetAsync($"/api/admin/users/{id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound,
            (await admin.PostAsync($"/api/admin/users/{id}/reset-password", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.PutAsJsonAsync($"/api/admin/users/{id}",
            new { fullName = "Ad", email, roles = new[] { AppRoles.Admin }, isActive = true })).StatusCode);

        // Doğrulanmamış kayıt aynı adresle personel açılmasını engellemez, doğrulanmış olan engeller.
        var squatted = NewEmail();
        await Register(squatted);
        foreach (var (address, expected) in new[]
                 { (squatted, HttpStatusCode.Created), (email, HttpStatusCode.BadRequest) })
        {
            Assert.Equal(expected, (await admin.PostAsJsonAsync("/api/admin/users",
                new { fullName = "Ad", email = address, roles = new[] { AppRoles.Press }, isActive = true })).StatusCode);
        }
    }

    [Fact]
    public async Task Requests_follow_the_account_until_it_is_deleted()
    {
        object request = new
        {
            category = "lighting", description = "Sokak lambası yanmıyor.", neighborhood = "Abide", phone = "05000000001",
        };
        async Task<string> Send(HttpClient client)
        {
            var response = await client.PostAsync("/api/requests", RequestForm.From(request));
            Assert.Equal(HttpStatusCode.Created, response.StatusCode);
            return (await response.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("trackingCode").GetString()!;
        }

        async Task<string[]> Mine(HttpClient client) =>
            (await client.GetFromJsonAsync<JsonElement>($"{Url}/requests")).EnumerateArray()
            .Select(r => r.GetProperty("trackingCode").GetString()!).ToArray();

        var (email, _, client) = await NewCitizen();
        var (_, _, other) = await NewCitizen();
        await Send(_public);
        var code = await Send(client);
        Assert.Equal([code], await Mine(client));
        Assert.Empty(await Mine(other));
        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.GetAsync($"{Url}/requests")).StatusCode);

        var expired = factory.NewClient();
        expired.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", "gecersiz");
        Assert.Equal(HttpStatusCode.Unauthorized, (await expired.PostAsync("/api/requests", RequestForm.From(request))).StatusCode);

        Assert.Equal(HttpStatusCode.BadRequest,
            (await client.PostAsJsonAsync($"{Url}/delete-account", new { password = "yanlis" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent,
            (await client.PostAsJsonAsync($"{Url}/delete-account", new { password = Password })).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync($"{Url}/requests")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Login(email)).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await _public.GetAsync($"/api/requests/{code}")).StatusCode);
    }

    [Fact]
    public async Task Stale_unconfirmed_accounts_are_removed()
    {
        var email = NewEmail();
        await Register(email);
        await factory.WithDbAsync(db => db.Users.Where(u => u.Email == email).ExecuteUpdateAsync(s =>
            s.SetProperty(u => u.PrivacyNoticeReadAt, DateTime.UtcNow.AddDays(-2))));
        await Register(NewEmail());
        await factory.WithDbAsync(async db => Assert.False(await db.Users.AnyAsync(u => u.Email == email)));
    }
}

public class CitizenRateLimitTests(StrictLoginFactory factory) : IClassFixture<StrictLoginFactory>
{
    [Fact]
    public async Task Too_many_attempts_are_throttled()
    {
        var client = factory.NewClient();
        object body = new { email = "yok@vatandas.test", password = "yanlis" };
        for (var i = 0; i < 2; i++)
            Assert.Equal(HttpStatusCode.Unauthorized, (await client.PostAsJsonAsync("/api/citizen/login", body)).StatusCode);
        Assert.Equal(HttpStatusCode.TooManyRequests, (await client.PostAsJsonAsync("/api/citizen/login", body)).StatusCode);
    }
}

public class EmailTests
{
    private sealed class FakeEnvironment(string name) : IHostEnvironment
    {
        public string EnvironmentName { get; set; } = name;
        public string ApplicationName { get; set; } = "";
        public string ContentRootPath { get; set; } = "";
        public IFileProvider ContentRootFileProvider { get; set; } = new NullFileProvider();
    }

    [Theory]
    [InlineData("Development", null, typeof(LogEmailSender))]
    [InlineData("Production", null, typeof(UnavailableEmailSender))]
    [InlineData("Development", "smtp.test", typeof(SmtpEmailSender))]
    public void Codes_are_logged_only_in_development(string environment, string? host, Type expected)
    {
        var configuration = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?>
        {
            ["Smtp:Host"] = host, ["Smtp:From"] = "belediye@agri.test",
        }).Build();
        var services = new ServiceCollection().AddLogging().AddSingleton<IConfiguration>(configuration)
            .AddEmail(configuration, new FakeEnvironment(environment)).BuildServiceProvider();
        Assert.IsType(expected, services.GetRequiredService<IEmailSender>());
    }

    [Fact]
    public async Task Smtp_sender_delivers_the_message()
    {
        using var listener = new TcpListener(IPAddress.Loopback, 0);
        listener.Start();
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(20));
        var received = ReceiveAsync(listener, timeout.Token);

        var sender = new SmtpEmailSender(Options.Create(new SmtpOptions
        {
            Host = "127.0.0.1", Port = ((IPEndPoint)listener.LocalEndpoint).Port,
            From = "belediye@agri.test", UseTls = false,
        }), NullLogger<SmtpEmailSender>.Instance);
        await sender.StartAsync(timeout.Token);
        sender.Send(new EmailMessage("ali@vatandas.test", "Konu", "Kod: 123456"));
        var session = await received;
        await sender.StopAsync(timeout.Token);

        Assert.Contains("RCPT TO:<ali@vatandas.test>", session);
        Assert.Contains("Kod: 123456", session);
    }

    private static async Task<string> ReceiveAsync(TcpListener listener, CancellationToken ct)
    {
        using var client = await listener.AcceptTcpClientAsync(ct);
        using var reader = new StreamReader(client.GetStream());
        await using var writer = new StreamWriter(client.GetStream()) { NewLine = "\r\n", AutoFlush = true };
        var lines = new List<string>();
        var inData = false;
        await writer.WriteLineAsync("220 test");
        while (await reader.ReadLineAsync(ct) is { } line)
        {
            lines.Add(line);
            if (inData && line != ".") continue;
            if (line == "QUIT") break;
            await writer.WriteLineAsync(line == "DATA" ? "354 devam" : "250 tamam");
            if (line == ".") break;
            inData = line == "DATA";
        }

        return string.Join("\n", lines);
    }
}

public class EmailUnavailableTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    [Fact]
    public async Task Registration_is_refused_when_codes_cannot_be_sent()
    {
        factory.Emails.IsAvailable = false;
        var response = await factory.NewClient().PostAsJsonAsync("/api/citizen/register", new
        {
            fullName = "Ali", email = "ali@vatandas.test", password = "Vatandas-Sifre-1", privacyNoticeRead = true,
        });
        Assert.Equal(HttpStatusCode.ServiceUnavailable, response.StatusCode);
        await factory.WithDbAsync(async db => Assert.False(await db.Users.AnyAsync(u => u.IsCitizen)));
    }
}
