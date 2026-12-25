using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Tests;

public class TenderTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string AdminUrl = "/api/admin/tenders";
    private const string Link = "https://www.agri.bel.tr/ihale/70-ton-komur/6/";
    private readonly HttpClient _public = factory.NewClient();

    private static object Body(
        string? url = Link, string title = "Kömür alımı", string? number = " E-1 ",
        string? tenderAt = "2027-01-10T14:00:00+03:00", bool published = true) =>
        new { title, summary = " ", number, tenderAt, officialUrl = url, isPublished = published };

    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    [Fact]
    public async Task Draft_becomes_public_when_published_and_can_be_deleted()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var id = (await Json(await press.PostAsJsonAsync(AdminUrl, Body(published: false)))).GetProperty("id").GetString();
        Assert.Equal(HttpStatusCode.NotFound, (await _public.GetAsync($"/api/tenders/{id}")).StatusCode);

        var published = await Json(await press.PutAsJsonAsync($"{AdminUrl}/{id}", Body()));
        var item = await Json(await _public.GetAsync($"/api/tenders/{id}"));
        Assert.Equal("E-1", item.GetProperty("number").GetString());
        Assert.Equal("2027-01-10T11:00:00Z", item.GetProperty("tenderAt").GetString());
        Assert.Equal(Link, item.GetProperty("officialUrl").GetString());
        Assert.Equal(JsonValueKind.Null, item.GetProperty("summary").ValueKind);
        Assert.Contains((await Json(await _public.GetAsync("/api/tenders"))).EnumerateArray(),
            t => t.GetProperty("id").GetString() == id);

        // Düzeltme yayın tarihini değiştirmez.
        var edited = await Json(await press.PutAsJsonAsync($"{AdminUrl}/{id}", Body(title: "Yeni", tenderAt: null)));
        Assert.Equal(published.GetProperty("publishedAt").GetDateTime(), edited.GetProperty("publishedAt").GetDateTime());
        Assert.Equal(JsonValueKind.Null, edited.GetProperty("tenderAt").ValueKind);

        Assert.Equal(HttpStatusCode.NoContent, (await press.DeleteAsync($"{AdminUrl}/{id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await _public.GetAsync($"/api/tenders/{id}")).StatusCode);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("www.agri.bel.tr/ihale")]
    [InlineData("/ihale/6")]
    [InlineData("javascript:alert(1)")]
    [InlineData("file:///etc/passwd")]
    public async Task Only_web_links_are_accepted(string? url)
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        Assert.Equal(HttpStatusCode.BadRequest, (await press.PostAsJsonAsync(AdminUrl, Body(url))).StatusCode);
    }

    [Fact]
    public async Task Only_admin_and_press_can_manage()
    {
        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.GetAsync(AdminUrl)).StatusCode);
        var whiteDesk = await factory.SignInAsync(AppRoles.WhiteDesk);
        Assert.Equal(HttpStatusCode.Forbidden, (await whiteDesk.PostAsJsonAsync(AdminUrl, Body())).StatusCode);
    }
}
