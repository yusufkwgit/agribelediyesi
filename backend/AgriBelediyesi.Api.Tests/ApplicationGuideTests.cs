using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using AgriBelediyesi.Api.Data;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Tests;

public class ApplicationGuideTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string Url = "/api/application-guides";
    private const string AdminUrl = "/api/admin/application-guides";
    private readonly HttpClient _public = factory.NewClient();

    private static object Section(string? title, string? body = "- Kimlik") => new { title, body };

    private static object Body(
        string? title, bool published = true, int order = 0, string? phone = null, string? url = null,
        object[]? sections = null) => new
        {
            title, summary = " ", phone, onlineUrl = url, sortOrder = order, isPublished = published,
            sections = sections ?? [Section("Belgeler")],
        };

    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    private static async Task<string> Create(HttpClient client, object body) =>
        (await Json(await client.PostAsJsonAsync(AdminUrl, body))).GetProperty("id").GetString()!;

    private static string[] Titles(JsonElement list) =>
        list.EnumerateArray().Select(g => g.GetProperty("title").GetString()!).ToArray();

    [Fact]
    public async Task Sections_keep_their_order_after_edits()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var id = await Create(press, Body("Nikah", phone: " 0472 215 11 90 ", url: "https://ornek.test/a",
            sections: [Section(" Belgeler ", "- Kimlik\n- Fotoğraf\n"), Section("Başvuru")]));

        var guide = await Json(await _public.GetAsync($"{Url}/{id}"));
        Assert.Equal(["Belgeler", "Başvuru"], Titles(guide.GetProperty("sections")));
        Assert.Equal("- Kimlik\n- Fotoğraf", guide.GetProperty("sections")[0].GetProperty("body").GetString());
        Assert.Equal("0472 215 11 90", guide.GetProperty("phone").GetString());
        Assert.Equal(JsonValueKind.Null, guide.GetProperty("summary").ValueKind);
        Assert.EndsWith("Z", guide.GetProperty("updatedAt").GetString());

        var saved = await Json(await press.PutAsJsonAsync($"{AdminUrl}/{id}", Body("Nikah",
            sections: [Section("Ücret"), Section("Başvuru"), Section("Belgeler")])));
        Assert.Equal(["Ücret", "Başvuru", "Belgeler"], Titles(saved.GetProperty("sections")));
        guide = await Json(await _public.GetAsync($"{Url}/{id}"));
        Assert.Equal(["Ücret", "Başvuru", "Belgeler"], Titles(guide.GetProperty("sections")));
    }

    [Fact]
    public async Task Drafts_are_hidden_and_list_follows_sort_order()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        await Create(press, Body("Liste C", order: 1));
        await Create(press, Body("Liste B", order: 2));
        await Create(press, Body("Liste A", order: 2));
        var draft = await Create(press, Body("Liste taslak", published: false, sections: []));

        Assert.Equal(["Liste C", "Liste A", "Liste B"],
            Titles(await Json(await _public.GetAsync(Url))).Where(t => t.StartsWith("Liste")));
        Assert.Equal(HttpStatusCode.NotFound, (await _public.GetAsync($"{Url}/{draft}")).StatusCode);
        Assert.Contains("Liste taslak", Titles(await Json(await press.GetAsync(AdminUrl))));

        Assert.Equal(HttpStatusCode.NoContent, (await press.DeleteAsync($"{AdminUrl}/{draft}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await press.GetAsync($"{AdminUrl}/{draft}")).StatusCode);
    }

    [Fact]
    public async Task Invalid_guides_are_rejected()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        object[] invalid =
        [
            Body(null), Body(" "), Body("X", order: -1), Body("X", phone: "ara beni"),
            Body("X", url: "javascript:alert(1)"), Body("X", url: "agri.bel.tr"),
            Body("X", sections: []), Body("X", sections: [null!]), Body("X", sections: [Section(" ")]),
            Body("X", sections: [Section("A", null)]), Body("X", sections: [Section("A", new string('a', 5001))]),
        ];
        foreach (var body in invalid)
            Assert.Equal(HttpStatusCode.BadRequest, (await press.PostAsJsonAsync(AdminUrl, body)).StatusCode);
    }

    [Fact]
    public async Task Only_admin_and_press_can_manage()
    {
        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.GetAsync(AdminUrl)).StatusCode);
        var whiteDesk = await factory.SignInAsync(AppRoles.WhiteDesk);
        Assert.Equal(HttpStatusCode.Forbidden, (await whiteDesk.PostAsJsonAsync(AdminUrl, Body("W"))).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await (await factory.SignInAsync(AppRoles.Admin)).GetAsync(AdminUrl)).StatusCode);
    }

    /// <summary>Başlangıç metinleri panelden düzeltilip kaydedilebilmeli ve iki kez eklenmemeli.</summary>
    [Fact]
    public async Task Seed_adds_editable_drafts_once()
    {
        var sql = await File.ReadAllTextAsync(Path.Combine(AppContext.BaseDirectory, "basvuru-rehberi.sql"));
        await factory.WithDbAsync(async db =>
        {
            await db.Database.OpenConnectionAsync();
            for (var i = 0; i < 2; i++)
            {
                await using var command = new SqlCommand(sql, (SqlConnection)db.Database.GetDbConnection());
                await command.ExecuteNonQueryAsync();
            }
        });

        var press = await factory.SignInAsync(AppRoles.Press);
        var guides = (await Json(await press.GetAsync(AdminUrl))).EnumerateArray()
            .Where(g => g.GetProperty("title").GetString()!.EndsWith("İşlemleri")).ToList();
        Assert.Equal(6, guides.Count);
        foreach (var guide in guides)
        {
            Assert.False(guide.GetProperty("isPublished").GetBoolean());
            Assert.NotEmpty(guide.GetProperty("sections").EnumerateArray());
            await Json(await press.PutAsJsonAsync($"{AdminUrl}/{guide.GetProperty("id").GetString()}", guide));
        }
    }
}
