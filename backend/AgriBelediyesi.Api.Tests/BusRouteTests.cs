using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Tests;

public class BusRouteTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string Url = "/api/bus-routes";
    private const string AdminUrl = "/api/admin/bus-routes";
    private readonly HttpClient _public = factory.NewClient();

    private static object Stop(string name, string direction = "gidis", double? latitude = null, double? longitude = null) =>
        new { name, direction, latitude, longitude };

    private static object Schedule(string dayType, string direction, params string[] departures) =>
        new { dayType, direction, departures = departures.Select(d => $"{d}:00") };

    private static object Body(
        string? code, string name = "Merkez - Otogar", bool active = true, int order = 0,
        object[]? stops = null, object[]? schedules = null) => new
        {
            code, name, startPoint = "Kent Meydanı", endPoint = "Otogar", description = " ",
            isActive = active, sortOrder = order, stops = stops ?? [], schedules = schedules ?? [],
        };

    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    private static async Task<string> Create(HttpClient client, object body) =>
        (await Json(await client.PostAsJsonAsync(AdminUrl, body))).GetProperty("id").GetString()!;

    private async Task<string[]> Codes(string search) =>
        (await Json(await _public.GetAsync($"{Url}?search={Uri.EscapeDataString(search)}")))
        .EnumerateArray().Select(r => r.GetProperty("code").GetString()!).ToArray();

    private static string[] Stops(JsonElement route) => route.GetProperty("stops").EnumerateArray()
        .Select(s => $"{s.GetProperty("direction").GetString()}:{s.GetProperty("name").GetString()}").ToArray();

    private static string[] Schedules(JsonElement route) => route.GetProperty("schedules").EnumerateArray()
        .Select(s => $"{s.GetProperty("direction").GetString()}/{s.GetProperty("dayType").GetString()}: " +
            string.Join(" ", s.GetProperty("departures").EnumerateArray().Select(d => d.GetString()![..5])))
        .ToArray();

    [Fact]
    public async Task Citizens_see_stops_and_times_in_order_after_edits()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var id = await Create(press, Body("D1",
            stops: [Stop("Otogar", "donus"), Stop(" Meydan ", latitude: 39.72, longitude: 43.05), Stop("Belediye")],
            schedules: [Schedule("pazar", "gidis", "09:00"), Schedule("haftaIci", "gidis", "07:30", "06:30", "07:30")]));

        var route = await Json(await _public.GetAsync($"{Url}/{id}"));
        Assert.Equal(["gidis:Meydan", "gidis:Belediye", "donus:Otogar"], Stops(route));
        Assert.Equal(39.72, route.GetProperty("stops")[0].GetProperty("latitude").GetDouble());
        Assert.Equal(["gidis/haftaIci: 06:30 07:30", "gidis/pazar: 09:00"], Schedules(route));
        Assert.Equal(JsonValueKind.Null, route.GetProperty("description").ValueKind);

        // Aynı saat kalır, biri silinir, yenisi eklenir; durakların yeri değişir.
        await Json(await press.PutAsJsonAsync($"{AdminUrl}/{id}", Body("D1",
            stops: [Stop("Belediye"), Stop("Meydan")],
            schedules: [Schedule("haftaIci", "gidis", "06:30", "08:00"), Schedule("cumartesi", "donus", "10:00")])));
        route = await Json(await _public.GetAsync($"{Url}/{id}"));
        Assert.Equal(["gidis:Belediye", "gidis:Meydan"], Stops(route));
        Assert.Equal(["gidis/haftaIci: 06:30 08:00", "donus/cumartesi: 10:00"], Schedules(route));
    }

    [Fact]
    public async Task Search_ignores_case_and_turkish_letters()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        await Create(press, Body("S10", "Üniversite Hattı", order: 5));
        await Create(press, Body("S2", "Hastane Hattı", order: 5, stops: [Stop("Işık Sokağı"), Stop("Işık Sokağı", "donus")]));
        await Create(press, Body("S1", "Üniversite Ek", order: 9));

        Assert.Equal(["S10", "S1"], await Codes("ÜNİVERSİTE"));
        Assert.Equal(["S10", "S1"], await Codes("universite"));
        Assert.Equal(["S2"], await Codes("ışık sokagi"));
        Assert.Equal(["S2"], await Codes("s2 hastane"));
        Assert.Empty(await Codes("olmayan"));
        Assert.Equal(["S2", "S10", "S1"], (await Codes("")).Where(c => c.StartsWith('S')));
    }

    [Fact]
    public async Task Inactive_routes_are_hidden_and_deleted_ones_are_gone()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var id = await Create(press, Body("P1", active: false,
            stops: [Stop("Durak")], schedules: [Schedule("pazar", "gidis", "09:00")]));
        Assert.Empty(await Codes("P1"));
        Assert.Equal(HttpStatusCode.NotFound, (await _public.GetAsync($"{Url}/{id}")).StatusCode);
        var row = (await Json(await press.GetAsync(AdminUrl))).EnumerateArray()
            .Single(r => r.GetProperty("id").GetString() == id);
        Assert.False(row.GetProperty("isActive").GetBoolean());
        Assert.Equal(1, row.GetProperty("stopCount").GetInt32());
        Assert.Equal(1, row.GetProperty("departureCount").GetInt32());

        Assert.Equal(HttpStatusCode.NoContent, (await press.DeleteAsync($"{AdminUrl}/{id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await press.GetAsync($"{AdminUrl}/{id}")).StatusCode);
    }

    [Fact]
    public async Task Code_is_unique()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        await Create(press, Body("U1"));
        var id = await Create(press, Body("U2"));
        Assert.Equal(HttpStatusCode.Conflict, (await press.PostAsJsonAsync(AdminUrl, Body(" u1 "))).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await press.PutAsJsonAsync($"{AdminUrl}/{id}", Body("U1"))).StatusCode);
        await Json(await press.PutAsJsonAsync($"{AdminUrl}/{id}", Body("U2", "Yeni ad")));
    }

    [Fact]
    public async Task Invalid_routes_are_rejected()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        object[] invalid =
        [
            Body(null), Body(" "), Body("X", order: -1),
            Body("X", stops: [Stop(" ")]), Body("X", stops: [Stop("A", "yan")]),
            Body("X", stops: [Stop("A", latitude: 39.7)]), Body("X", stops: [Stop("A", latitude: 139, longitude: 43)]),
            Body("X", stops: [null!]), Body("X", schedules: [null!]),
            Body("X", schedules: [Schedule("bayram", "gidis", "09:00")]),
            Body("X", schedules: [Schedule("pazar", "gidis", "25:00")]),
        ];
        foreach (var body in invalid)
            Assert.Equal(HttpStatusCode.BadRequest, (await press.PostAsJsonAsync(AdminUrl, body)).StatusCode);
    }

    [Fact]
    public async Task Only_admin_and_press_can_manage()
    {
        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.GetAsync(AdminUrl)).StatusCode);
        var whiteDesk = await factory.SignInAsync(AppRoles.WhiteDesk);
        Assert.Equal(HttpStatusCode.Forbidden, (await whiteDesk.PostAsJsonAsync(AdminUrl, Body("W1"))).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await (await factory.SignInAsync(AppRoles.Admin)).GetAsync(AdminUrl)).StatusCode);
    }
}
