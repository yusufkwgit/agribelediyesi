using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Tests;

public class PharmacyTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string PharmaciesUrl = "/api/admin/pharmacies";
    private const string DaysUrl = "/api/admin/duty-days";
    private static readonly DateOnly Today = TurkeyTime.DateOf(DateTime.UtcNow);

    private static object Body(string name = "Şifa Eczanesi", string? district = "merkez", string? phone = "0472 215 00 00") =>
        new { name, district, phone, address = "Cumhuriyet Caddesi No:1" };

    private static object Duty(string[] ids, string start = "18:00:00", string end = "08:00:00") =>
        new { startsAt = start, endsAt = end, pharmacyIds = ids };

    private static string Url(DateOnly date) => $"{DaysUrl}/{date:yyyy-MM-dd}";

    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    private static async Task<string> Create(HttpClient client, string name, string district = "merkez") =>
        (await Json(await client.PostAsJsonAsync(PharmaciesUrl, Body(name, district)))).GetProperty("id").GetString()!;

    private static async Task Save(HttpClient client, DateOnly date, params string[] ids) =>
        Assert.Equal(HttpStatusCode.NoContent, (await client.PutAsJsonAsync(Url(date), Duty(ids))).StatusCode);

    [Theory]
    // Türkiye saatiyle 25 Aralık 23.30, 26 Aralık 02.00, 07.59, 08.00 ve bitişi 09.00 olan nöbette 08.30.
    [InlineData("2026-12-25T20:30:00Z", "08:00", "2026-12-25")]
    [InlineData("2026-12-25T23:00:00Z", "08:00", "2026-12-25")]
    [InlineData("2026-12-26T04:59:00Z", null, "2026-12-25")]
    [InlineData("2026-12-26T05:00:00Z", "08:00", "2026-12-26")]
    [InlineData("2026-12-26T05:30:00Z", "09:00", "2026-12-25")]
    public void Duty_lasts_until_the_next_morning(string now, string? previousEnd, string expected) =>
        Assert.Equal(DateOnly.Parse(expected), DutyDay.ActiveDate(
            DateTimeOffset.Parse(now).UtcDateTime, previousEnd is null ? null : TimeOnly.Parse(previousEnd)));

    [Fact]
    public async Task Citizens_see_the_active_duty()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var patnos = await Create(press, "Patnos Eczanesi", "patnos");
        var merkez = await Create(press, "Aras Eczanesi");
        var other = await Create(press, "Başka Gün Eczanesi");
        // Test hangi saatte çalışırsa çalışsın geçerli gün doldurulur.
        var active = DutyDay.ActiveDate(DateTime.UtcNow, new TimeOnly(8, 0));
        await Save(press, active, patnos, merkez);
        await Save(press, active.AddDays(active == Today ? -1 : 1), other);

        var roster = await Json(await factory.NewClient().GetAsync("/api/pharmacies/on-duty"));
        Assert.Equal(active.ToString("yyyy-MM-dd"), roster.GetProperty("date").GetString());
        Assert.Equal(TurkeyTime.ToUtc(active, new TimeOnly(18, 0)), roster.GetProperty("startsAt").GetDateTime());
        Assert.Equal(TurkeyTime.ToUtc(active.AddDays(1), new TimeOnly(8, 0)), roster.GetProperty("endsAt").GetDateTime());
        Assert.Equal(["Aras Eczanesi", "Patnos Eczanesi"],
            roster.GetProperty("pharmacies").EnumerateArray().Select(p => p.GetProperty("name").GetString()));
        Assert.Equal("patnos", roster.GetProperty("pharmacies")[1].GetProperty("district").GetString());
    }

    [Fact]
    public async Task Day_can_be_replaced_and_cleared()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var (a, b) = (await Create(press, "A"), await Create(press, "B"));
        var date = Today.AddDays(20);
        var range = $"{DaysUrl}?from={date:yyyy-MM-dd}&to={date:yyyy-MM-dd}";

        await Save(press, date, a, a);
        await Save(press, date, b);
        var day = Assert.Single((await Json(await press.GetAsync(range))).EnumerateArray());
        Assert.Equal([b], day.GetProperty("pharmacyIds").EnumerateArray().Select(i => i.GetString()));
        Assert.Equal("18:00:00", day.GetProperty("startsAt").GetString());

        await Save(press, date);
        Assert.Empty((await Json(await press.GetAsync(range))).EnumerateArray());
    }

    [Fact]
    public async Task Pharmacy_with_upcoming_duty_cannot_be_deleted()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var id = await Create(press, "Silinecek");
        var date = Today.AddDays(30);
        await Save(press, date, id);
        await Save(press, Today.AddDays(-5), id);

        var conflict = await press.DeleteAsync($"{PharmaciesUrl}/{id}");
        Assert.Equal(HttpStatusCode.Conflict, conflict.StatusCode);
        Assert.Contains($"{date:dd.MM.yyyy}",
            (await conflict.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("detail").GetString());

        await Save(press, date);
        Assert.Equal(HttpStatusCode.NoContent, (await press.DeleteAsync($"{PharmaciesUrl}/{id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await press.GetAsync($"{PharmaciesUrl}/{id}")).StatusCode);
    }

    [Fact]
    public async Task Pharmacy_can_be_edited()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var url = $"{PharmaciesUrl}/{await Create(press, "Önce")}";
        await Json(await press.PutAsJsonAsync(url, Body("Sonra", "tutak")));
        var item = await Json(await press.GetAsync(url));
        Assert.Equal("Sonra", item.GetProperty("name").GetString());
        Assert.Equal("tutak", item.GetProperty("district").GetString());
    }

    [Fact]
    public async Task Invalid_requests_are_rejected()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        foreach (var body in new[] { Body(name: " "), Body(district: null), Body(district: "van"), Body(phone: "yok") })
            Assert.Equal(HttpStatusCode.BadRequest, (await press.PostAsJsonAsync(PharmaciesUrl, body)).StatusCode);

        var id = await Create(press, "Geçerli");
        foreach (var body in new[] { Duty([id], "08:00:00", "18:00:00"), Duty([Guid.NewGuid().ToString()]), new { } })
            Assert.Equal(HttpStatusCode.BadRequest, (await press.PutAsJsonAsync(Url(Today), body)).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await press.PutAsJsonAsync($"{DaysUrl}/yarin", Duty([id]))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest,
            (await press.GetAsync($"{DaysUrl}?from=2026-01-01&to=2027-01-01")).StatusCode);
    }

    [Fact]
    public async Task Only_admin_and_press_can_manage()
    {
        var whiteDesk = await factory.SignInAsync(AppRoles.WhiteDesk);
        foreach (var url in new[] { PharmaciesUrl, $"{DaysUrl}?from=2026-01-01&to=2026-01-02" })
        {
            Assert.Equal(HttpStatusCode.Unauthorized, (await factory.NewClient().GetAsync(url)).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await whiteDesk.GetAsync(url)).StatusCode);
        }
    }
}
