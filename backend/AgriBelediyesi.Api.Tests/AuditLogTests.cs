using System.Net;
using System.Net.Http.Json;
using System.Reflection;
using System.Text.Json;
using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Images;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Routing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Options;
using SkiaSharp;

namespace AgriBelediyesi.Api.Tests;

public class AuditLogTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string Url = "/api/admin/audit-logs";

    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    private static async Task<string> IdOf(HttpClient client) =>
        (await Json(await client.GetAsync("/api/auth/me"))).GetProperty("id").GetString()!;

    /// <summary>Kullanıcının giriş dışındaki işlemleri, eskiden yeniye.</summary>
    private async Task<List<AuditLog>> LogsOf(HttpClient client)
    {
        var id = await IdOf(client);
        List<AuditLog> logs = [];
        await factory.WithDbAsync(async db => logs = await db.AuditLogs
            .Where(a => a.UserId == id && a.Action != AuditAction.SignedIn).OrderBy(a => a.Id).ToListAsync());
        return logs;
    }

    private static string[] Summary(IEnumerable<AuditLog> logs) =>
        logs.Select(a => $"{a.Action} {a.TargetName} {a.Detail}".TrimEnd()).ToArray();

    [Theory]
    [InlineData("announcements", AuditModule.Announcements)]
    [InlineData("news", AuditModule.News)]
    [InlineData("events", AuditModule.Events)]
    [InlineData("tenders", AuditModule.Tenders)]
    [InlineData("obituaries", AuditModule.Obituaries)]
    [InlineData("application-guides", AuditModule.ApplicationGuides)]
    public async Task Content_changes_are_recorded(string path, AuditModule module)
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        object Body(string name, bool isPublished) => path switch
        {
            "announcements" => new { title = name, summary = "Özet", category = "infrastructure", isPublished },
            "news" => new { title = name, summary = "Özet", category = "parks", isPublished },
            "events" => new
            {
                title = name, category = "theatre", venue = "Merkez", startsAt = DateTimeOffset.UtcNow, isPublished,
            },
            "tenders" => new { title = name, officialUrl = "https://ornek.test/ihale", isPublished },
            "obituaries" => new
            {
                fullName = name, neighborhood = "Fatih", funeralDate = "2026-12-29", status = "noonPrayer",
                mosque = "Ulu Camii", cemetery = "Şehir", isPublished,
            },
            _ => new { title = name, sortOrder = 0, isPublished, sections = new[] { new { title = "Belge", body = "Kimlik" } } },
        };

        var id = (await Json(await press.PostAsJsonAsync($"/api/admin/{path}", Body("A", false))))
            .GetProperty("id").GetString();
        var url = $"/api/admin/{path}/{id}";
        await Json(await press.PutAsJsonAsync(url, Body("A", true)));
        await Json(await press.PutAsJsonAsync(url, Body("B", true)));
        await Json(await press.PutAsJsonAsync(url, Body("B", false)));
        Assert.Equal(HttpStatusCode.NoContent, (await press.DeleteAsync(url)).StatusCode);
        // Başarısız istekler iz bırakmaz.
        Assert.Equal(HttpStatusCode.NotFound, (await press.DeleteAsync(url)).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await press.PostAsJsonAsync($"/api/admin/{path}", new { })).StatusCode);
        await Json(await press.PostAsJsonAsync($"/api/admin/{path}", Body("C", true)));

        var logs = await LogsOf(press);
        Assert.Equal(
            ["Created A", "Published A", "Updated B", "Unpublished B", "Deleted B", "Created C Doğrudan yayımlandı"],
            Summary(logs));
        Assert.All(logs, a => Assert.Equal((module, "Test"), (a.Module, a.UserName)));
        Assert.All(logs.Take(5), a => Assert.Equal(id, a.TargetId));
    }

    [Fact]
    public async Task Bus_routes_pharmacies_and_duties_are_recorded()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        object Route(bool isActive) => new
        {
            code = "D1", name = "Otogar", startPoint = "A", endPoint = "B", isActive, sortOrder = 0,
            stops = new[] { new { name = "Durak", direction = "gidis" } }, schedules = Array.Empty<object>(),
        };
        var route = (await Json(await press.PostAsJsonAsync("/api/admin/bus-routes", Route(true)))).GetProperty("id");
        await Json(await press.PutAsJsonAsync($"/api/admin/bus-routes/{route}", Route(false)));
        await press.DeleteAsync($"/api/admin/bus-routes/{route}");

        var pharmacy = new { name = "Şifa", district = "merkez", phone = "0472 215 00 00", address = "Cadde" };
        var id = (await Json(await press.PostAsJsonAsync("/api/admin/pharmacies", pharmacy))).GetProperty("id");
        await Json(await press.PutAsJsonAsync($"/api/admin/pharmacies/{id}", pharmacy));
        foreach (string[] ids in new string[][] { [$"{id}"], [$"{id}"], [], [] })
        {
            Assert.Equal(HttpStatusCode.NoContent, (await press.PutAsJsonAsync("/api/admin/duty-days/2031-05-04",
                new { startsAt = "18:00:00", endsAt = "08:00:00", pharmacyIds = ids })).StatusCode);
        }

        await press.DeleteAsync($"/api/admin/pharmacies/{id}");

        Assert.Equal(
            [
                "Created D1 · Otogar", "Updated D1 · Otogar Pasife alındı", "Deleted D1 · Otogar",
                "Created Şifa", "Updated Şifa",
                "Created 04.05.2031 Şifa", "Updated 04.05.2031 Şifa", "Deleted 04.05.2031", "Deleted Şifa",
            ],
            Summary(await LogsOf(press)));
    }

    [Fact]
    public async Task Request_views_and_changes_are_recorded_without_personal_data()
    {
        using var bitmap = new SKBitmap(20, 10);
        using var photo = bitmap.Encode(SKEncodedImageFormat.Png, 100);
        var code = (await Json(await factory.NewClient().PostAsync("/api/requests", RequestForm.From(new
        {
            category = "lighting", description = "Gizli metin", neighborhood = "Abide", fullName = "Gizli Kişi",
            phone = "0500 000 00 01",
        }, [photo.ToArray()])))).GetProperty("trackingCode").GetString()!;
        var staff = await factory.SignInAsync(AppRoles.WhiteDesk);
        var id = (await Json(await staff.GetAsync($"/api/admin/requests?search={code}")))
            .GetProperty("items")[0].GetProperty("id").GetString();
        var url = $"/api/admin/requests/{id}";

        var photoId = (await Json(await staff.GetAsync(url))).GetProperty("photos")[0].GetString();
        Assert.Equal(HttpStatusCode.OK, (await staff.GetAsync($"{url}/photos/{photoId}")).StatusCode);
        await Json(await staff.GetAsync(url));
        await Json(await staff.PutAsync(url, RequestForm.From(new { status = "cozuldu", reply = "Gizli yanıt" })));
        await Json(await staff.PutAsync(url, RequestForm.From(new { status = "cozuldu", reply = "" })));
        for (var i = 0; i < 2; i++)
        {
            await Json(await staff.PutAsync(url,
                RequestForm.From(new { status = "cozuldu" }, afterPhoto: photo.ToArray())));
        }

        await Json(await staff.PutAsync(url, RequestForm.From(new { status = "cozuldu", removeAfterPhoto = true })));

        // Yalnızca fotoğrafı açan da görüntülemiş sayılır.
        var other = await factory.SignInAsync(AppRoles.Admin);
        Assert.Equal(HttpStatusCode.OK, (await other.GetAsync($"{url}/photos/{photoId}")).StatusCode);

        var logs = await LogsOf(staff);
        Assert.Equal(
            [
                $"Viewed {code}", $"Updated {code} Durum: Alındı → Çözüldü; Yanıt yazıldı",
                $"Updated {code} Yanıt kaldırıldı", $"Updated {code} Sonrası fotoğrafı eklendi",
                $"Updated {code} Sonrası fotoğrafı değiştirildi", $"Updated {code} Sonrası fotoğrafı kaldırıldı",
            ],
            Summary(logs));
        Assert.Equal([$"Viewed {code}"], Summary(await LogsOf(other)));
        Assert.DoesNotContain("Gizli", JsonSerializer.Serialize(logs));
    }

    [Fact]
    public async Task User_management_is_recorded_without_passwords()
    {
        var admin = await factory.SignInAsync(AppRoles.Admin);
        var email = $"{Guid.NewGuid():N}@agri.test";
        object Body(string fullName, bool isActive, params string[] roles) => new { fullName, email, roles, isActive };
        var created = await Json(await admin.PostAsJsonAsync("/api/admin/users", Body("Ayşe", true, AppRoles.Press)));
        var id = created.GetProperty("user").GetProperty("id").GetString();
        await Json(await admin.PutAsJsonAsync($"/api/admin/users/{id}",
            Body("Ayşe Y.", false, AppRoles.WhiteDesk, AppRoles.Press)));
        var reset = await Json(await admin.PostAsync($"/api/admin/users/{id}/reset-password", null));
        // Kayıtlı adres reddedilir ve iz bırakmaz.
        Assert.Equal(HttpStatusCode.BadRequest,
            (await admin.PostAsJsonAsync("/api/admin/users", Body("Kopya", true, AppRoles.Press))).StatusCode);

        var logs = await LogsOf(admin);
        Assert.Equal(
            [
                "Created Ayşe Yetki: Basın",
                "Updated Ayşe Y. Eski ad: Ayşe; Yetki: Basın → Basın, Beyaz Masa; Pasife alındı",
                "PasswordReset Ayşe Y.",
            ],
            Summary(logs));
        var text = JsonSerializer.Serialize(logs);
        Assert.DoesNotContain(created.GetProperty("temporaryPassword").GetString()!, text);
        Assert.DoesNotContain(reset.GetProperty("temporaryPassword").GetString()!, text);
    }

    [Fact]
    public async Task Sign_ins_and_password_changes_are_recorded()
    {
        var email = await factory.CreateUserAsync(role: AppRoles.Press);
        var client = factory.NewClient();
        Task<HttpResponseMessage> Login(string address, string password) =>
            client.PostAsJsonAsync("/api/auth/login", new LoginRequest(address, password));

        await Login(email, "yanlis");
        var auth = (await Json(await Login(email, ApiFactory.Password)));
        client.DefaultRequestHeaders.Authorization = new("Bearer", auth.GetProperty("accessToken").GetString());
        await client.PostAsJsonAsync("/api/auth/change-password", new ChangePasswordRequest("yanlis", "Yeni-Sifre-456"));
        await Json(await client.PostAsJsonAsync("/api/auth/change-password",
            new ChangePasswordRequest(ApiFactory.Password, "Yeni-Sifre-456")));
        var passive = await factory.CreateUserAsync(isActive: false);
        await Login(passive, ApiFactory.Password);
        // Kayıtlı olmayan adres yazılmaz; şifre yanlışlıkla bu alana girilmiş olabilir.
        await Login("yok@agri.test", "yanlis");

        await factory.WithDbAsync(async db =>
        {
            async Task<string[]> Of(string address)
            {
                var id = (await db.Users.SingleAsync(u => u.Email == address)).Id;
                return Summary(await db.AuditLogs.Where(a => a.UserId == id).OrderBy(a => a.Id).ToListAsync());
            }

            Assert.Equal(["SignInFailed  Şifre hatalı", "SignedIn", "PasswordChanged"], await Of(email));
            Assert.Equal(["SignInFailed  Hesap pasif"], await Of(passive));
        });
    }

    [Fact]
    public async Task Admin_filters_and_pages_the_list()
    {
        var admin = await factory.SignInAsync(AppRoles.Admin);
        var userId = Guid.NewGuid().ToString();
        AuditLog Log(string at, AuditModule module, string name) => new()
        {
            CreatedAt = DateTime.Parse(at).ToUniversalTime(), UserId = userId, UserName = "Ayşe", Module = module,
            Action = AuditAction.Updated, TargetName = name,
        };
        await factory.WithDbAsync(async db =>
        {
            // Türkiye saatiyle 9 Mart 23.59, 10 Mart 00.00, 10 Mart 23.59 ve 11 Mart 00.00.
            db.AuditLogs.Add(Log("2025-03-09T20:59:00Z", AuditModule.News, "önce"));
            await db.SaveChangesAsync();
            db.AuditLogs.Add(Log("2025-03-09T21:00:00Z", AuditModule.News, "ilk"));
            await db.SaveChangesAsync();
            db.AuditLogs.Add(Log("2025-03-10T20:59:00Z", AuditModule.Events, "son"));
            await db.SaveChangesAsync();
            db.AuditLogs.Add(Log("2025-03-10T21:00:00Z", AuditModule.News, "sonra"));
            await db.SaveChangesAsync();
        });

        async Task<string[]> Names(string query) =>
            (await Json(await admin.GetAsync($"{Url}?userId={userId}&{query}"))).GetProperty("items").EnumerateArray()
            .Select(a => a.GetProperty("targetName").GetString()!).ToArray();

        Assert.Equal(["sonra", "son", "ilk", "önce"], await Names(""));
        Assert.Equal(["son", "ilk"], await Names("from=2025-03-10&to=2025-03-10"));
        Assert.Equal(["sonra", "ilk", "önce"], await Names("module=news"));

        await factory.WithDbAsync(async db =>
        {
            db.AuditLogs.AddRange(Enumerable.Range(0, 50).Select(i => Log("2025-04-01T00:00:00Z", AuditModule.Users, $"{i}")));
            await db.SaveChangesAsync();
        });
        var first = await Json(await admin.GetAsync($"{Url}?userId={userId}"));
        Assert.Equal(50, first.GetProperty("items").GetArrayLength());
        Assert.True(first.GetProperty("hasMore").GetBoolean());
        var last = first.GetProperty("items")[49];
        Assert.Equal("users", last.GetProperty("module").GetString());
        Assert.EndsWith("Z", last.GetProperty("createdAt").GetString());
        var second = await Json(await admin.GetAsync($"{Url}?userId={userId}&before={last.GetProperty("id")}"));
        Assert.Equal(4, second.GetProperty("items").GetArrayLength());
        Assert.False(second.GetProperty("hasMore").GetBoolean());
    }

    [Fact]
    public async Task Only_admins_read_and_nobody_changes_the_records()
    {
        Assert.Equal(HttpStatusCode.Unauthorized, (await factory.NewClient().GetAsync(Url)).StatusCode);
        foreach (var role in new[] { AppRoles.Press, AppRoles.WhiteDesk })
            Assert.Equal(HttpStatusCode.Forbidden, (await (await factory.SignInAsync(role)).GetAsync(Url)).StatusCode);

        var admin = await factory.SignInAsync(AppRoles.Admin);
        Assert.Equal(HttpStatusCode.MethodNotAllowed, (await admin.DeleteAsync(Url)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.DeleteAsync($"{Url}/1")).StatusCode);
    }

    [Fact]
    public async Task Only_logs_past_their_retention_are_deleted()
    {
        var cleaner = factory.Services.GetServices<IHostedService>().OfType<AuditLogCleaner>().Single();
        var name = $"{Guid.NewGuid()}";
        var limit = DateTime.UtcNow.AddMonths(-24);
        AuditLog Log(DateTime createdAt) => new()
        {
            CreatedAt = createdAt, UserId = "x", UserName = "Test", Module = AuditModule.News,
            Action = AuditAction.Created, TargetName = name,
        };
        // Birden fazla parçada silinecek kadar eski kayıt.
        await factory.WithDbAsync(async db =>
        {
            db.AuditLogs.AddRange(Enumerable.Range(1, 2001).Select(i => Log(limit.AddDays(-i))));
            db.AuditLogs.AddRange(Log(limit.AddDays(1)), Log(DateTime.UtcNow));
            await db.SaveChangesAsync();
        });

        Assert.Equal(2001, await cleaner.CleanAsync());
        Assert.Equal(0, await cleaner.CleanAsync());
        await factory.WithDbAsync(async db =>
            Assert.Equal(2, await db.AuditLogs.CountAsync(a => a.TargetName == name)));
    }

    [Theory]
    [InlineData("0")]
    [InlineData("-24")]
    public async Task Retention_cannot_be_turned_into_deleting_everything(string months)
    {
        await using var invalid = factory.WithWebHostBuilder(b => b.UseSetting("AuditLogs:RetentionMonths", months));
        Assert.Throws<OptionsValidationException>(() => invalid.Services);
    }

    [Fact]
    public void Every_panel_controller_that_writes_uses_the_logger()
    {
        var missing = typeof(Program).Assembly.GetTypes()
            .Where(t => t.GetCustomAttribute<RouteAttribute>()?.Template.StartsWith("api/admin/") == true)
            .Where(t => t.GetMethods().Any(m => m.GetCustomAttributes<HttpMethodAttribute>()
                .Any(a => a.HttpMethods.Any(method => method != "GET"))))
            .Where(t => t.GetConstructors().Single().GetParameters().All(p => p.ParameterType != typeof(AuditLogger)))
            .Select(t => t.Name);
        // Görsel yükleme kendi başına bir içerik değiştirmez; onu kullanan kayıt yazılır.
        Assert.Equal([nameof(AdminImagesController)], missing);
    }
}
