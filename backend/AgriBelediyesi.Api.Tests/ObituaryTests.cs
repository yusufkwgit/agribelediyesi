using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Tests;

public class ObituaryTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string AdminUrl = "/api/admin/obituaries";
    private readonly HttpClient _public = factory.NewClient();

    private static object Body(
        string name = "Fatma Demir", object? date = null, string? status = "noonPrayer", int? age = 71,
        string? mosque = "Ulu Camii", bool published = true) => new
        {
            fullName = name, age, neighborhood = "Fatih Mahallesi", funeralDate = date ?? Day(0), status, mosque,
            cemetery = "Şehir Mezarlığı", condolenceAddress = " ", isPublished = published,
        };

    private static string Day(int offset) =>
        TurkeyTime.DateOf(DateTime.UtcNow).AddDays(offset).ToString("yyyy-MM-dd");

    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    private async Task<List<string>> PublicNames(string prefix) =>
        (await Json(await _public.GetAsync("/api/obituaries"))).EnumerateArray()
        .Select(o => o.GetProperty("fullName").GetString()!).Where(n => n.StartsWith(prefix)).ToList();

    [Fact]
    public async Task List_has_current_notices_by_day_then_prayer()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        (string Name, int Day, string Status, bool Published)[] items =
        [
            ("L gömüldü", 0, "buried", true), ("L ikindi", 0, "afternoonPrayer", true), ("L öğle", 0, "noonPrayer", true),
            ("L yarın", 1, "noonPrayer", true), ("L taziye", -2, "buried", true), ("L eski", -3, "buried", true),
            ("L taslak", 0, "noonPrayer", false),
        ];
        foreach (var (name, day, status, published) in items)
            await Json(await press.PostAsJsonAsync(AdminUrl, Body(name, Day(day), status, published: published)));

        Assert.Equal(["L yarın", "L öğle", "L ikindi", "L gömüldü", "L taziye"], await PublicNames("L "));
        var past = (await Json(await press.GetAsync(AdminUrl))).EnumerateArray()
            .Where(o => o.GetProperty("isPast").GetBoolean()).Select(o => o.GetProperty("fullName").GetString());
        Assert.Equal(["L eski"], past);
    }

    [Theory]
    // Türkiye'de 24 Aralık 23.30 ve 25 Aralık 00.30.
    [InlineData("2026-12-24T20:30:00Z", "2026-12-22")]
    [InlineData("2026-12-24T21:30:00Z", "2026-12-23")]
    public void Day_changes_at_midnight_in_Turkey(string now, string oldest) =>
        Assert.Equal(DateOnly.Parse(oldest), Obituary.OldestVisible(DateTimeOffset.Parse(now).UtcDateTime));

    [Fact]
    public async Task Notice_can_be_edited_and_deleted()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var created = await Json(await press.PostAsJsonAsync(AdminUrl, Body("D önce", age: null)));
        Assert.Equal(JsonValueKind.Null, created.GetProperty("age").ValueKind);
        Assert.Equal(JsonValueKind.Null, created.GetProperty("condolenceAddress").ValueKind);
        Assert.Equal(Day(0), created.GetProperty("funeralDate").GetString());

        var url = $"{AdminUrl}/{created.GetProperty("id").GetString()}";
        await Json(await press.PutAsJsonAsync(url, Body("D sonra", status: "buried")));
        Assert.Equal(["D sonra"], await PublicNames("D "));
        Assert.Equal(HttpStatusCode.NoContent, (await press.DeleteAsync(url)).StatusCode);
        Assert.Empty(await PublicNames("D "));
        Assert.Equal(HttpStatusCode.NotFound, (await press.GetAsync(url)).StatusCode);
    }

    [Fact]
    public async Task Invalid_notices_are_rejected()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        object[] invalid =
        [
            Body(name: " "), Body(date: "25.12.2026"), Body(status: null), Body(status: "yok"),
            Body(age: -1), Body(age: 131), Body(mosque: null),
        ];
        foreach (var body in invalid)
            Assert.Equal(HttpStatusCode.BadRequest, (await press.PostAsJsonAsync(AdminUrl, body)).StatusCode);
    }

    [Fact]
    public async Task Only_admin_and_press_can_manage()
    {
        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.GetAsync(AdminUrl)).StatusCode);
        var whiteDesk = await factory.SignInAsync(AppRoles.WhiteDesk);
        Assert.Equal(HttpStatusCode.Forbidden, (await whiteDesk.PostAsJsonAsync(AdminUrl, Body())).StatusCode);
    }
}
