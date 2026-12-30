using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using AgriBelediyesi.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Tests;

public class NeighborhoodTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string RoadsUrl = "/api/admin/neighborhoods/roads";
    private const string NoticesUrl = "/api/admin/neighborhoods/notices";
    private readonly HttpClient _public = factory.NewClient();

    private static object Notice(
        string message, double startHours = -1, double endHours = 2, string kind = "waterCut",
        bool cityWide = false, string[]? neighborhoods = null) => new
        {
            kind, message, isCityWide = cityWide, neighborhoods = neighborhoods ?? ["Fatih Mahallesi"],
            startsAt = DateTime.UtcNow.AddHours(startHours), endsAt = DateTime.UtcNow.AddHours(endHours),
        };

    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    private async Task<JsonElement> Status() => await Json(await _public.GetAsync("/api/neighborhoods/status"));

    private async Task<List<string>> PublicMessages(string prefix) =>
        (await Status()).GetProperty("notices").EnumerateArray()
        .Select(n => n.GetProperty("message").GetString()!).Where(m => m.StartsWith(prefix)).ToList();

    private async Task<JsonElement?> PublicRoad(string name)
    {
        foreach (var road in (await Status()).GetProperty("roads").EnumerateArray())
            if (road.GetProperty("neighborhood").GetString() == name) return road;
        return null;
    }

    [Fact]
    public async Task Roads_are_set_together_updated_and_cleared()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        string[] names = ["Abide Mahallesi", "Gazi Mahallesi"];
        var all = await Json(await press.PutAsJsonAsync(RoadsUrl,
            new { neighborhoods = names, state = "closed", note = " Buzlanma var " }));
        Assert.Equal(Neighborhoods.All.Count, all.GetArrayLength());
        foreach (var name in names)
        {
            var road = (await PublicRoad(name))!.Value;
            Assert.Equal("closed", road.GetProperty("state").GetString());
            Assert.Equal("Buzlanma var", road.GetProperty("note").GetString());
        }

        await Json(await press.PutAsJsonAsync(RoadsUrl, new { neighborhoods = new[] { names[0] }, state = "open" }));
        Assert.Equal(JsonValueKind.Null, (await PublicRoad(names[0]))!.Value.GetProperty("note").ValueKind);
        Assert.Equal("closed", (await PublicRoad(names[1]))!.Value.GetProperty("state").GetString());

        await Json(await press.PutAsJsonAsync(RoadsUrl, new { neighborhoods = names, state = (string?)null }));
        Assert.Null(await PublicRoad(names[0]));
        Assert.Null(await PublicRoad(names[1]));
        await factory.WithDbAsync(async db =>
        {
            var logs = await db.AuditLogs.Where(a => a.Module == AuditModule.Neighborhoods &&
                a.TargetName == "Abide Mahallesi, Gazi Mahallesi").OrderBy(a => a.Id).ToListAsync();
            Assert.Equal(["Yol durumu: Kapalı", "Yol durumu: Kaldırıldı"], logs.Select(a => a.Detail));
        });
    }

    [Fact]
    public async Task Old_road_status_is_hidden_from_citizens()
    {
        const string name = "Murat Mahallesi";
        var press = await factory.SignInAsync(AppRoles.Press);
        await Json(await press.PutAsJsonAsync(RoadsUrl, new { neighborhoods = new[] { name }, state = "open" }));
        Assert.NotNull(await PublicRoad(name));
        var old = DateTime.UtcNow - RoadStatus.ValidFor;
        await factory.WithDbAsync(db => db.RoadStatuses.Where(r => r.Neighborhood == name)
            .ExecuteUpdateAsync(s => s.SetProperty(r => r.UpdatedAt, old)));

        Assert.Null(await PublicRoad(name));
        var admin = (await Json(await press.GetAsync(RoadsUrl))).EnumerateArray()
            .Single(r => r.GetProperty("neighborhood").GetString() == name);
        Assert.True(admin.GetProperty("isExpired").GetBoolean());
    }

    [Fact]
    public async Task Notices_disappear_after_they_end()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        object[] items =
        [
            Notice("Z planlı", 5, 8), Notice("Z sürüyor"),
            // Su gelmemiş olabilir; tahmini bitişten sonra 6 saat daha görünür.
            Notice("Z geciken", -9, -5), Notice("Z eski", -9, -6.1),
            Notice("Z don", kind: "winter", cityWide: true), Notice("Z biten don", -9, -0.1, kind: "winter"),
        ];
        foreach (var item in items) await Json(await press.PostAsJsonAsync(NoticesUrl, item));
        Assert.Equal(["Z don", "Z geciken", "Z planlı", "Z sürüyor"], (await PublicMessages("Z ")).Order());
        Assert.Equal(6, (await Json(await press.GetAsync(NoticesUrl))).EnumerateArray()
            .Count(n => n.GetProperty("message").GetString()!.StartsWith("Z ")));
    }

    [Fact]
    public async Task Notice_can_be_edited_and_deleted()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var created = await Json(await press.PostAsJsonAsync(NoticesUrl, Notice("D önce")));
        var url = $"{NoticesUrl}/{created.GetProperty("id").GetString()}";
        var updated = await Json(await press.PutAsJsonAsync(url, Notice("D sonra", cityWide: true)));
        Assert.Equal(0, updated.GetProperty("neighborhoods").GetArrayLength());
        Assert.Equal("D sonra", (await Json(await press.GetAsync(url))).GetProperty("message").GetString());
        Assert.Equal(["D sonra"], await PublicMessages("D "));
        Assert.Equal(HttpStatusCode.NoContent, (await press.DeleteAsync(url)).StatusCode);
        Assert.Empty(await PublicMessages("D "));
        Assert.Equal(HttpStatusCode.NotFound, (await press.DeleteAsync(url)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await press.PutAsJsonAsync(url, Notice("D"))).StatusCode);
    }

    [Fact]
    public async Task Invalid_input_is_rejected()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        object[] notices =
        [
            Notice(" "), Notice("x", 2, 1), Notice("x", 0, 24 * 31), Notice("x", kind: "yok"),
            Notice("x", neighborhoods: []), Notice("x", neighborhoods: ["Olmayan Mahallesi"]), Notice(new string('a', 301)),
        ];
        foreach (var body in notices)
            Assert.Equal(HttpStatusCode.BadRequest, (await press.PostAsJsonAsync(NoticesUrl, body)).StatusCode);
        object[] roads =
        [
            new { state = "open" }, new { neighborhoods = Array.Empty<string>(), state = "open" },
            new { neighborhoods = new[] { "Olmayan Mahallesi" }, state = "open" },
            new { neighborhoods = new[] { "Fatih Mahallesi" }, state = "yok" },
        ];
        foreach (var body in roads)
            Assert.Equal(HttpStatusCode.BadRequest, (await press.PutAsJsonAsync(RoadsUrl, body)).StatusCode);
    }

    [Fact]
    public async Task Only_admin_and_press_can_manage()
    {
        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.GetAsync(RoadsUrl)).StatusCode);
        var whiteDesk = await factory.SignInAsync(AppRoles.WhiteDesk);
        Assert.Equal(HttpStatusCode.Forbidden, (await whiteDesk.PostAsJsonAsync(NoticesUrl, Notice("x"))).StatusCode);
    }
}
