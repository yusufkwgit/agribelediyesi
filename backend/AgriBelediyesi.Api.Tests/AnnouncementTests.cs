using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;

namespace AgriBelediyesi.Api.Tests;

public class AnnouncementTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string AdminUrl = "/api/admin/announcements";
    private readonly HttpClient _public = factory.NewClient();

    private async Task<HttpClient> SignIn(string? role)
    {
        var client = factory.NewClient();
        var response = await client.PostAsJsonAsync("/api/auth/login",
            new LoginRequest(await factory.CreateUserAsync(role: role), ApiFactory.Password));
        var auth = await response.Content.ReadFromJsonAsync<AuthResponse>();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", auth!.AccessToken);
        return client;
    }

    private static object Body(string title = "Su kesintisi", bool published = false, string category = "infrastructure") =>
        new { title, summary = "Özet", content = "Tam metin", category, isPublished = published };

    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    private async Task<bool> IsListed(string id) =>
        (await Json(await _public.GetAsync("/api/announcements"))).EnumerateArray()
            .Any(a => a.GetProperty("id").GetString() == id);

    [Fact]
    public async Task Draft_is_hidden_until_published_and_keeps_its_first_date()
    {
        var press = await SignIn(AppRoles.Press);
        var id = (await Json(await press.PostAsJsonAsync(AdminUrl, Body()))).GetProperty("id").GetString()!;
        Assert.False(await IsListed(id));
        Assert.Equal(HttpStatusCode.NotFound, (await _public.GetAsync($"/api/announcements/{id}")).StatusCode);

        await Json(await press.PutAsJsonAsync($"{AdminUrl}/{id}", Body(published: true)));
        Assert.True(await IsListed(id));
        var detail = await Json(await _public.GetAsync($"/api/announcements/{id}"));
        Assert.Equal("Tam metin", detail.GetProperty("content").GetString());
        Assert.Equal("infrastructure", detail.GetProperty("category").GetString());
        var firstDate = detail.GetProperty("publishedAt").GetString()!;
        Assert.EndsWith("Z", firstDate);

        await Json(await press.PutAsJsonAsync($"{AdminUrl}/{id}", Body()));
        Assert.False(await IsListed(id));
        await Json(await press.PutAsJsonAsync($"{AdminUrl}/{id}", Body(published: true)));
        Assert.Equal(firstDate, (await Json(await _public.GetAsync($"/api/announcements/{id}")))
            .GetProperty("publishedAt").GetString());
    }

    [Fact]
    public async Task Public_list_is_newest_first_and_limited()
    {
        var press = await SignIn(AppRoles.Press);
        await Json(await press.PostAsJsonAsync(AdminUrl, Body("Eski", published: true)));
        await Json(await press.PostAsJsonAsync(AdminUrl, Body("Yeni", published: true)));

        var items = await Json(await _public.GetAsync("/api/announcements?limit=1"));
        Assert.Equal("Yeni", Assert.Single(items.EnumerateArray()).GetProperty("title").GetString());
        Assert.Equal(HttpStatusCode.BadRequest, (await _public.GetAsync("/api/announcements?limit=0")).StatusCode);
    }

    [Fact]
    public async Task Only_admin_and_press_can_manage()
    {
        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.PostAsJsonAsync(AdminUrl, Body())).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await (await SignIn(null)).GetAsync(AdminUrl)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden,
            (await (await SignIn(AppRoles.WhiteDesk)).PostAsJsonAsync(AdminUrl, Body())).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await (await SignIn(AppRoles.Admin)).GetAsync(AdminUrl)).StatusCode);
    }

    [Fact]
    public async Task Invalid_input_is_rejected()
    {
        var press = await SignIn(AppRoles.Press);
        object[] invalid =
        [
            Body(title: "  "), Body(title: new string('a', 201)), Body(category: "yok"),
            new { title = "Başlık", summary = "Özet" },
        ];
        foreach (var body in invalid)
            Assert.Equal(HttpStatusCode.BadRequest, (await press.PostAsJsonAsync(AdminUrl, body)).StatusCode);
    }

    [Fact]
    public async Task Deleted_announcement_is_gone()
    {
        var press = await SignIn(AppRoles.Press);
        var id = (await Json(await press.PostAsJsonAsync(AdminUrl, Body(published: true)))).GetProperty("id").GetString()!;
        Assert.Equal(HttpStatusCode.NoContent, (await press.DeleteAsync($"{AdminUrl}/{id}")).StatusCode);
        Assert.False(await IsListed(id));
        Assert.Equal(HttpStatusCode.NotFound, (await press.DeleteAsync($"{AdminUrl}/{id}")).StatusCode);
    }
}
