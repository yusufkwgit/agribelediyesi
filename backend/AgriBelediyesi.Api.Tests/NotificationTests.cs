using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using System.Text.RegularExpressions;
using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Notifications;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Tests;

public class NotificationTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string Url = "/api/citizen/notifications";
    private const string PreferencesUrl = "/api/citizen/notification-preferences";
    private const string AdminUrl = "/api/admin/notifications";
    private const string Password = "Vatandas-Sifre-1";
    private readonly HttpClient _public = factory.NewClient();

    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    private async Task<HttpClient> NewCitizen()
    {
        var email = $"{Guid.NewGuid():N}@vatandas.test";
        await _public.PostAsJsonAsync("/api/citizen/register",
            new { fullName = "Ali Veli", email, password = Password, privacyNoticeRead = true });
        var code = Regex.Match(factory.Emails.Sent.Last(m => m.To == email).Body, @"\b\d{6}\b").Value;
        var session = await Json(await _public.PostAsJsonAsync("/api/citizen/confirm-email",
            new { email, code, password = Password }));
        var client = factory.NewClient();
        client.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", session.GetProperty("accessToken").GetString());
        return client;
    }

    /// <summary>Testler aynı veritabanını paylaşır; yalnızca <paramref name="title"/> başlıklılar döner.</summary>
    private static async Task<List<JsonElement>> Find(HttpClient client, string title, string url = Url) =>
        (await Json(await client.GetAsync(url))).GetProperty("items").EnumerateArray()
        .Where(n => n.GetProperty("title").GetString() == title).ToList();

    private static async Task<int> Unread(HttpClient client) =>
        (await Json(await client.GetAsync(Url))).GetProperty("unreadCount").GetInt32();

    private static string NewTitle() => $"Başlık {Guid.NewGuid():N}";

    private static object Content(string path, string title, bool isPublished) => path switch
    {
        "news" => new { title, summary = "Özet", category = "parks", isPublished },
        "announcements" => new { title, summary = "Özet", category = "infrastructure", isPublished },
        _ => new { title, officialUrl = "https://ornek.test/ihale", isPublished },
    };

    private static async Task<JsonElement> Send(HttpClient staff, string title, string category = "announcements") =>
        await Json(await staff.PostAsJsonAsync(AdminUrl, new { title, message = "Mesaj", category }));

    private static async Task<string> Submit(HttpClient client) =>
        (await Json(await client.PostAsync("/api/requests", RequestForm.From(new
        {
            category = "lighting", description = "Gizli metin", neighborhood = "Abide", phone = "0500 000 00 01",
        })))).GetProperty("trackingCode").GetString()!;

    [Theory]
    [InlineData("news", "news", "news", "Özet")]
    [InlineData("announcements", "announcements", "announcement", "Özet")]
    [InlineData("tenders", "tenders", "tender", "Yeni ihale ilanı yayımlandı.")]
    public async Task First_publication_notifies_everyone_once(
        string path, string category, string target, string message)
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var citizen = await NewCitizen();
        var title = NewTitle();
        var id = (await Json(await press.PostAsJsonAsync($"/api/admin/{path}", Content(path, title, false))))
            .GetProperty("id").GetString();
        var url = $"/api/admin/{path}/{id}";
        Assert.Empty(await Find(citizen, title));

        await Json(await press.PutAsJsonAsync(url, Content(path, title, true)));
        await Json(await press.PutAsJsonAsync(url, Content(path, title, true)));
        foreach (var item in new[] { Assert.Single(await Find(citizen, title)),
                     Assert.Single(await Find(_public, title, "/api/notifications")) })
        {
            Assert.Equal(category, item.GetProperty("category").GetString());
            Assert.Equal(target, item.GetProperty("target").GetString());
            Assert.Equal(id, item.GetProperty("targetId").GetString());
            Assert.Equal(message, item.GetProperty("message").GetString());
            Assert.False(item.GetProperty("isRead").GetBoolean());
        }

        // Yayından kalkınca görünmez, dönünce ikinci bildirim oluşmaz.
        await Json(await press.PutAsJsonAsync(url, Content(path, title, false)));
        Assert.Empty(await Find(citizen, title));
        await Json(await press.PutAsJsonAsync(url, Content(path, title, true)));
        Assert.Single(await Find(citizen, title));
        await press.DeleteAsync(url);
        Assert.Empty(await Find(citizen, title));

        var direct = NewTitle();
        await Json(await press.PostAsJsonAsync($"/api/admin/{path}", Content(path, direct, true)));
        Assert.Single(await Find(citizen, direct));
    }

    [Fact]
    public async Task Request_updates_reach_only_their_owner()
    {
        var owner = await NewCitizen();
        var other = await NewCitizen();
        var code = await Submit(owner);
        await Submit(_public); // Hesapsız talep bildirim oluşturmaz.
        var staff = await factory.SignInAsync(AppRoles.WhiteDesk);
        var id = (await Json(await staff.GetAsync($"/api/admin/requests?search={code}")))
            .GetProperty("items")[0].GetProperty("id").GetString();
        foreach (var (status, reply) in new[]
                 {
                     ("inceleniyor", null), ("inceleniyor", "Gizli yanıt"), ("inceleniyor", "Gizli yanıt"),
                     ("cozuldu", "Gizli son"), ("cozuldu", null),
                 })
        {
            await Json(await staff.PutAsJsonAsync($"/api/admin/requests/{id}", new { status, reply }));
        }

        async Task<List<JsonElement>> Personal(HttpClient client, string url = Url) =>
            (await Json(await client.GetAsync(url))).GetProperty("items").EnumerateArray()
            .Where(n => n.GetProperty("category").GetString() == "whiteDesk").ToList();

        var items = await Personal(owner);
        Assert.Equal(
            ["Talebiniz çözüldü", "Talebinize yanıt verildi", "Talebiniz inceleniyor", "Talebiniz alındı"],
            items.Select(n => n.GetProperty("title").GetString()));
        Assert.All(items, n => Assert.Equal(code, n.GetProperty("trackingCode").GetString()));
        Assert.Contains("yanıtını okumak için", items[0].GetProperty("message").GetString());
        Assert.DoesNotContain("Gizli", JsonSerializer.Serialize(items));

        Assert.Empty(await Personal(other));
        Assert.Empty(await Personal(_public, "/api/notifications"));
        Assert.Equal(HttpStatusCode.NotFound,
            (await other.PutAsync($"{Url}/{items[0].GetProperty("id")}/read", null)).StatusCode);
    }

    [Fact]
    public async Task Reading_is_kept_per_citizen()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var (first, second) = (await NewCitizen(), await NewCitizen());
        var (title, later) = (NewTitle(), NewTitle());
        var id = (await Send(press, title)).GetProperty("id").GetInt64();
        await Send(press, later);

        var unread = await Unread(first);
        for (var i = 0; i < 2; i++)
            Assert.Equal(HttpStatusCode.NoContent, (await first.PutAsync($"{Url}/{id}/read", null)).StatusCode);
        Assert.Equal(unread - 1, await Unread(first));
        Assert.True((await Find(first, title))[0].GetProperty("isRead").GetBoolean());
        Assert.False((await Find(second, title))[0].GetProperty("isRead").GetBoolean());

        // Ekranda olmayan yeni bildirim okunmamış kalır.
        Assert.Equal(HttpStatusCode.NoContent,
            (await second.PostAsJsonAsync($"{Url}/read-all", new { upToId = id })).StatusCode);
        Assert.True((await Find(second, title))[0].GetProperty("isRead").GetBoolean());
        Assert.False((await Find(second, later))[0].GetProperty("isRead").GetBoolean());
        await second.PostAsJsonAsync($"{Url}/read-all", new { upToId = long.MaxValue });
        Assert.Equal(0, await Unread(second));

        Assert.Equal(HttpStatusCode.BadRequest, (await second.PostAsJsonAsync($"{Url}/read-all", new { })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound,
            (await second.PutAsync($"{Url}/{long.MaxValue}/read", null)).StatusCode);
    }

    [Fact]
    public async Task Preferences_hide_their_own_category()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var (citizen, other) = (await NewCitizen(), await NewCitizen());
        var all = new NotificationPreferences(true, true, true, true);
        Assert.Equal(all, await citizen.GetFromJsonAsync<NotificationPreferences>(PreferencesUrl));

        await Submit(citizen);
        Dictionary<string, string> titles = new() { ["whiteDesk"] = "Talebiniz alındı" };
        foreach (var category in new[] { "news", "announcements", "tenders" })
            await Send(press, titles[category] = NewTitle(), category);

        foreach (var (muted, preferences) in new[]
                 {
                     ("whiteDesk", all with { WhiteDesk = false }), ("news", all with { News = false }),
                     ("announcements", all with { Announcements = false }), ("tenders", all with { Tenders = false }),
                 })
        {
            await Json(await citizen.PutAsJsonAsync(PreferencesUrl, preferences));
            Assert.Equal(preferences, await citizen.GetFromJsonAsync<NotificationPreferences>(PreferencesUrl));
            foreach (var (category, title) in titles)
                Assert.Equal(category == muted ? 0 : 1, (await Find(citizen, title)).Count);
        }

        Assert.Single(await Find(other, titles["tenders"]));
        Assert.Equal(HttpStatusCode.BadRequest,
            (await citizen.PutAsJsonAsync(PreferencesUrl, new { news = true })).StatusCode);
    }

    [Fact]
    public async Task Old_notifications_leave_the_list()
    {
        var title = NewTitle();
        await factory.WithDbAsync(async db =>
        {
            foreach (var days in new[] { NotificationFeed.VisibleDays - 1, NotificationFeed.VisibleDays + 1 })
            {
                db.Notifications.Add(new Notification
                {
                    CreatedAt = DateTime.UtcNow.AddDays(-days), Title = title, Message = $"{days}",
                    Category = NotificationCategory.News,
                });
            }

            await db.SaveChangesAsync();
        });
        var item = Assert.Single(await Find(_public, title, "/api/notifications"));
        Assert.Equal($"{NotificationFeed.VisibleDays - 1}", item.GetProperty("message").GetString());
    }

    [Fact]
    public async Task Deleting_the_account_removes_its_notifications()
    {
        var citizen = await NewCitizen();
        await Submit(citizen);
        await Send(await factory.SignInAsync(AppRoles.Press), NewTitle());
        await citizen.PostAsJsonAsync($"{Url}/read-all", new { upToId = long.MaxValue });
        await citizen.PutAsJsonAsync(PreferencesUrl, new NotificationPreferences(true, false, true, true));
        string? userId = null;
        await factory.WithDbAsync(async db => userId = await db.Notifications.OrderByDescending(n => n.Id)
            .Where(n => n.UserId != null).Select(n => n.UserId).FirstAsync());

        Assert.Equal(HttpStatusCode.NoContent,
            (await citizen.PostAsJsonAsync("/api/citizen/delete-account", new { password = Password })).StatusCode);
        await factory.WithDbAsync(async db =>
        {
            Assert.False(await db.Notifications.AnyAsync(n => n.UserId == userId));
            Assert.False(await db.NotificationReads.AnyAsync(r => r.UserId == userId));
            Assert.False(await db.NotificationPreferences.AnyAsync(p => p.UserId == userId));
        });
    }

    [Fact]
    public async Task Staff_send_a_notification_and_it_is_recorded()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var news = (await Json(await press.PostAsJsonAsync("/api/admin/news", Content("news", NewTitle(), true))))
            .GetProperty("id").GetString();
        var draft = (await Json(await press.PostAsJsonAsync("/api/admin/news", Content("news", NewTitle(), false))))
            .GetProperty("id").GetString();
        var title = NewTitle();

        var sent = await Json(await press.PostAsJsonAsync(AdminUrl,
            new { title = $" {title} ", message = "Mesaj", category = "tenders", target = "news", targetId = news }));
        Assert.Equal("Test", sent.GetProperty("sentBy").GetString());
        var item = Assert.Single(await Find(_public, title, "/api/notifications"));
        Assert.Equal(news, item.GetProperty("targetId").GetString());
        await Json(await press.PostAsJsonAsync(AdminUrl, new
        {
            title, message = "Mesaj", category = "news", target = "link", url = "https://www.agri.bel.tr",
        }));

        foreach (object invalid in new object[]
                 {
                     new { title = "", message = "Mesaj", category = "news" },
                     new { title, message = "", category = "news" },
                     new { title, message = "Mesaj" },
                     new { title, message = "Mesaj", category = "whiteDesk" },
                     new { title, message = "Mesaj", category = "news", target = "news", targetId = draft },
                     new { title, message = "Mesaj", category = "news", target = "news" },
                     new { title, message = "Mesaj", category = "news", target = "request", targetId = news },
                     new { title, message = "Mesaj", category = "news", target = "link", url = "javascript:alert(1)" },
                     new { title, message = "Mesaj", category = "news", url = "https://www.agri.bel.tr" },
                 })
        {
            Assert.Equal(HttpStatusCode.BadRequest, (await press.PostAsJsonAsync(AdminUrl, invalid)).StatusCode);
        }

        await factory.WithDbAsync(async db => Assert.Equal(2, await db.AuditLogs.CountAsync(a =>
            a.Module == AuditModule.Notifications && a.Action == AuditAction.Sent && a.TargetName == title)));
    }

    [Fact]
    public async Task History_hides_personal_notifications_from_press()
    {
        await Submit(await NewCitizen());
        var press = await factory.SignInAsync(AppRoles.Press);
        var title = NewTitle();
        await Send(press, title);
        await Json(await press.PostAsJsonAsync("/api/admin/news", Content("news", $"{title} oto", true)));

        async Task<JsonElement[]> History(HttpClient client, string query = "") =>
            (await Json(await client.GetAsync($"{AdminUrl}{query}"))).GetProperty("items").EnumerateArray().ToArray();

        var seen = await History(press);
        Assert.Equal([$"{title} oto", title], seen.Take(2).Select(n => n.GetProperty("title").GetString()));
        Assert.Equal(JsonValueKind.Null, seen[0].GetProperty("sentBy").ValueKind);
        Assert.DoesNotContain(seen, n => n.GetProperty("isPersonal").GetBoolean());
        Assert.Empty(await History(press, "?category=whiteDesk"));

        var admin = await factory.SignInAsync(AppRoles.Admin);
        Assert.All(await History(admin, "?category=whiteDesk"), n => Assert.True(n.GetProperty("isPersonal").GetBoolean()));
        Assert.NotEmpty(await History(admin, "?category=whiteDesk"));
        var next = await History(press, $"?before={seen[0].GetProperty("id")}");
        Assert.Equal(title, next[0].GetProperty("title").GetString());
    }

    [Fact]
    public async Task Only_the_right_accounts_are_allowed()
    {
        var citizen = await NewCitizen();
        var press = await factory.SignInAsync(AppRoles.Press);
        var whiteDesk = await factory.SignInAsync(AppRoles.WhiteDesk);
        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.GetAsync(Url)).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.GetAsync(PreferencesUrl)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await press.GetAsync(Url)).StatusCode);
        foreach (var client in new[] { citizen, whiteDesk })
        {
            Assert.Equal(HttpStatusCode.Forbidden, (await client.GetAsync(AdminUrl)).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await client.PostAsJsonAsync(AdminUrl,
                new { title = "A", message = "B", category = "news" })).StatusCode);
        }
    }
}
