using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Tests;

public class DashboardTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string Url = "/api/admin/dashboard";

    private static async Task<JsonElement> Get(HttpClient client, string url = Url)
    {
        var response = await client.GetAsync(url);
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    [Theory]
    [InlineData(AppRoles.Admin, true, true, true)]
    [InlineData(AppRoles.Press, true, false, false)]
    [InlineData(AppRoles.WhiteDesk, false, true, false)]
    [InlineData(null, false, false, false)]
    public async Task Each_role_gets_only_its_own_sections(string? role, bool content, bool requests, bool logs)
    {
        var dashboard = await Get(await factory.SignInAsync(role));
        bool Has(string name) => dashboard.GetProperty(name).ValueKind != JsonValueKind.Null;
        Assert.Equal((content, requests, logs), (Has("content"), Has("requests"), Has("recentLogs")));
    }

    [Fact]
    public async Task Guests_are_rejected() =>
        Assert.Equal(HttpStatusCode.Unauthorized, (await factory.NewClient().GetAsync(Url)).StatusCode);

    [Fact]
    public async Task Content_counts_pending_drafts_events_and_missing_duties()
    {
        var now = DateTime.UtcNow;
        var today = TurkeyTime.DateOf(now);
        Event Event(int startsInDays, bool published)
        {
            var item = new Event { Title = "E", Venue = "V", IsPublished = published };
            item.Schedule(now.AddDays(startsInDays), null);
            return item;
        }

        Obituary Obituary(int day, bool published) => new()
        {
            FullName = "O", Neighborhood = "N", Mosque = "M", Cemetery = "C", FuneralDate = today.AddDays(day),
            IsPublished = published,
        };
        await factory.WithDbAsync(async db =>
        {
            db.AddRange(
                new NewsArticle { Title = "1", Summary = "S" }, new NewsArticle { Title = "2", Summary = "S" },
                new NewsArticle { Title = "3", Summary = "S", IsPublished = true },
                Event(3, true), Event(4, true), Event(3, false), Event(-5, true), Event(-5, false),
                Obituary(0, false), Obituary(-10, false), Obituary(0, true),
                new ApplicationGuide { Title = "R" },
                new DutyDay { Date = today, StartsAt = new(18, 0), EndsAt = new(8, 0) });
            await db.SaveChangesAsync();
        });

        var content = (await Get(await factory.SignInAsync(AppRoles.Press))).GetProperty("content");
        Assert.Equal(["news:2", "events:1", "obituaries:1", "applicationGuides:1"],
            content.GetProperty("drafts").EnumerateArray()
                .Select(d => $"{d.GetProperty("module").GetString()}:{d.GetProperty("count")}"));
        Assert.Equal(2, content.GetProperty("upcomingEvents").GetInt32());
        Assert.Equal([today.AddDays(1).ToString("yyyy-MM-dd")],
            content.GetProperty("missingDuties").EnumerateArray().Select(d => d.GetString()!));
    }

    [Fact]
    public async Task Requests_are_summarized_without_personal_data()
    {
        var now = DateTime.UtcNow;
        var today = TurkeyTime.DateOf(now);
        var number = 0;
        CitizenRequest Request(
            DateTime createdAt, RequestStatus status, RequestCategory category, int? rating = null) => new()
        {
            TrackingCode = $"BM-{++number}", Description = "Gizli metin", Neighborhood = "Gizli mahalle",
            FullName = "Gizli Kişi", Phone = "05000000001", CreatedAt = createdAt, UpdatedAt = createdAt,
            Status = status, Category = category, Rating = rating,
        };
        Assert.Equal(JsonValueKind.Null, (await Get(await factory.SignInAsync(AppRoles.WhiteDesk)))
            .GetProperty("requests").GetProperty("satisfaction").ValueKind);
        // Türkiye gününün iki ucu; UTC'ye göre farklı günlere düşerler.
        var dayStart = TurkeyTime.ToUtc(today.AddDays(-5), TimeOnly.MinValue);
        var dayEnd = TurkeyTime.EndOf(today.AddDays(-5)).AddSeconds(-1);
        await factory.WithDbAsync(async db =>
        {
            db.Requests.AddRange(
                Request(dayStart, RequestStatus.Alindi, RequestCategory.Water),
                Request(dayEnd, RequestStatus.Cozuldu, RequestCategory.Road, 5),
                Request(now.AddDays(-7).AddMinutes(5), RequestStatus.Inceleniyor, RequestCategory.Water),
                Request(now.AddDays(-7).AddMinutes(-5), RequestStatus.Inceleniyor, RequestCategory.Water),
                Request(now.AddDays(-8), RequestStatus.Reddedildi, RequestCategory.Other),
                Request(TurkeyTime.ToUtc(today.AddDays(-29), TimeOnly.MinValue), RequestStatus.Cozuldu,
                    RequestCategory.Road, 4),
                // 30 günlük pencerenin hemen dışında, ama hâlâ açık.
                Request(TurkeyTime.EndOf(today.AddDays(-30)).AddSeconds(-1), RequestStatus.Alindi, RequestCategory.Parks));
            await db.SaveChangesAsync();
        });

        var staff = await factory.SignInAsync(AppRoles.WhiteDesk);
        var dashboard = await Get(staff);
        Assert.DoesNotContain("Gizli", dashboard.ToString());
        var requests = dashboard.GetProperty("requests");
        int Number(string name) => requests.GetProperty(name).GetInt32();
        Assert.Equal((2, 2, 2, 7), (Number("new"), Number("inProgress"), Number("overdue"), Number("overdueDays")));

        Assert.Equal((4.5, 2), (requests.GetProperty("satisfaction").GetProperty("average").GetDouble(),
            requests.GetProperty("satisfaction").GetProperty("count").GetInt32()));

        var daily = requests.GetProperty("daily").EnumerateArray().Select(d => d.GetProperty("count").GetInt32()).ToList();
        Assert.Equal(30, daily.Count);
        Assert.Equal(today.ToString("yyyy-MM-dd"), requests.GetProperty("daily")[29].GetProperty("date").GetString());
        Assert.Equal((1, 2, 0, 6), (daily[0], daily[24], daily[29], daily.Sum()));
        Assert.Equal(["water:3", "road:2", "other:1"], requests.GetProperty("categories").EnumerateArray()
            .Select(c => $"{c.GetProperty("category").GetString()}:{c.GetProperty("count")}"));

        // Ana sayfadaki sayı, listedeki "Geciken" filtresiyle aynıdır.
        var list = await Get(staff, "/api/admin/requests?overdue=true");
        Assert.Equal(["BM-4", "BM-7"],
            list.GetProperty("items").EnumerateArray().Select(r => r.GetProperty("trackingCode").GetString()!));
    }

    [Fact]
    public async Task Admin_sees_the_last_five_actions_without_sign_ins()
    {
        var admin = await factory.SignInAsync(AppRoles.Admin);
        for (var i = 1; i <= 6; i++)
        {
            await admin.PostAsJsonAsync("/api/admin/announcements",
                new { title = $"Duyuru {i}", summary = "Özet", category = "infrastructure", isPublished = true });
        }

        admin = await factory.SignInAsync(AppRoles.Admin);
        var logs = (await Get(admin)).GetProperty("recentLogs").EnumerateArray().ToList();
        Assert.Equal(["Duyuru 6", "Duyuru 5", "Duyuru 4", "Duyuru 3", "Duyuru 2"],
            logs.Select(a => a.GetProperty("targetName").GetString()!));
    }
}
