using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Tests;

public class EventTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string AdminUrl = "/api/admin/events";
    private readonly HttpClient _public = factory.NewClient();

    private static object Body(
        DateTimeOffset? startsAt, DateTimeOffset? endsAt = null, bool published = true, string category = "theatre",
        string? venue = "Kültür Merkezi", string? imageUrl = null) =>
        new { title = "Tiyatro", content = "Metin", category, venue, startsAt, endsAt, imageUrl, isPublished = published };

    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    private static async Task<string> Create(HttpClient client, object body) =>
        (await Json(await client.PostAsJsonAsync(AdminUrl, body))).GetProperty("id").GetString()!;

    private async Task<List<string>> PublicIds() =>
        (await Json(await _public.GetAsync("/api/events"))).EnumerateArray()
        .Select(e => e.GetProperty("id").GetString()!).ToList();

    [Fact]
    public async Task Upcoming_and_running_events_are_listed_soonest_first()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var now = DateTimeOffset.UtcNow;
        var later = await Create(press, Body(now.AddDays(9)));
        var soon = await Create(press, Body(now.AddDays(2)));
        var running = await Create(press, Body(now.AddDays(-3), now.AddDays(1)));
        var ended = await Create(press, Body(now.AddDays(-3), now.AddMinutes(-1)));
        var old = await Create(press, Body(now.AddDays(-2)));
        var draft = await Create(press, Body(now.AddDays(2), published: false));

        string[] mine = [later, soon, running, ended, old, draft];
        Assert.Equal([running, soon, later], (await PublicIds()).Where(mine.Contains));
        Assert.Equal(HttpStatusCode.OK, (await _public.GetAsync($"/api/events/{ended}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await _public.GetAsync($"/api/events/{draft}")).StatusCode);

        var admin = (await Json(await press.GetAsync(AdminUrl))).EnumerateArray()
            .ToDictionary(e => e.GetProperty("id").GetString()!, e => e.GetProperty("isPast").GetBoolean());
        Assert.True(admin[ended] && admin[old]);
        Assert.False(admin[running] || admin[soon] || admin[draft]);
    }

    [Theory]
    // Türkiye saatiyle 24 Aralık 23.30 ve 25 Aralık 00.30.
    [InlineData("2026-12-24T20:30:00Z", "2026-12-24T21:00:00Z")]
    [InlineData("2026-12-24T21:30:00Z", "2026-12-25T21:00:00Z")]
    public void Without_an_end_the_event_stays_until_midnight_in_Turkey(string start, string expected)
    {
        var item = new Event { Title = "", Venue = "" };
        item.Schedule(DateTimeOffset.Parse(start).UtcDateTime, null);
        Assert.Equal(DateTimeOffset.Parse(expected).UtcDateTime, item.VisibleUntil);
    }

    [Fact]
    public async Task Times_are_converted_to_utc()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var id = await Create(press, Body(DateTimeOffset.Parse("2099-05-01T14:00:00+03:00")));
        var detail = await Json(await _public.GetAsync($"/api/events/{id}"));
        Assert.Equal("2099-05-01T11:00:00Z", detail.GetProperty("startsAt").GetString());
        Assert.Equal(JsonValueKind.Null, detail.GetProperty("endsAt").ValueKind);
        Assert.Equal("theatre", detail.GetProperty("category").GetString());
    }

    [Fact]
    public async Task Invalid_events_are_rejected()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var start = DateTimeOffset.UtcNow.AddDays(1);
        object[] invalid =
        [
            Body(null), Body(start, start), Body(start, start.AddHours(-1)), Body(start, venue: " "),
            Body(start, category: "yok"), Body(DateTimeOffset.MinValue),
            Body(start, imageUrl: $"/uploads/{Guid.NewGuid():N}.jpg"),
        ];
        foreach (var body in invalid)
            Assert.Equal(HttpStatusCode.BadRequest, (await press.PostAsJsonAsync(AdminUrl, body)).StatusCode);
    }

    [Fact]
    public async Task Image_shared_with_news_is_deleted_only_when_unused()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var name = $"{Guid.NewGuid():N}.jpg";
        var file = Path.Combine(factory.UploadsPath, name);
        await File.WriteAllBytesAsync(file, [1]);
        var url = $"/uploads/{name}";
        var id = await Create(press, Body(DateTimeOffset.UtcNow.AddDays(1), imageUrl: url));
        var news = await Json(await press.PostAsJsonAsync("/api/admin/news",
            new { title = "a", summary = "b", category = "parks", imageUrl = url, isPublished = false }));

        await press.DeleteAsync($"/api/admin/news/{news.GetProperty("id").GetString()}");
        Assert.True(File.Exists(file));
        await Json(await press.PutAsJsonAsync($"{AdminUrl}/{id}", Body(DateTimeOffset.UtcNow.AddDays(1))));
        Assert.False(File.Exists(file));
        Assert.Equal(HttpStatusCode.NoContent, (await press.DeleteAsync($"{AdminUrl}/{id}")).StatusCode);
    }

    [Fact]
    public async Task Only_admin_and_press_can_manage()
    {
        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.GetAsync(AdminUrl)).StatusCode);
        var whiteDesk = await factory.SignInAsync(AppRoles.WhiteDesk);
        Assert.Equal(HttpStatusCode.Forbidden, (await whiteDesk.GetAsync(AdminUrl)).StatusCode);
    }
}
