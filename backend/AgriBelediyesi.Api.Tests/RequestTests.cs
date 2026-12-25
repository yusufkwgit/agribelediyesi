using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using AgriBelediyesi.Api.Data;
using SkiaSharp;

namespace AgriBelediyesi.Api.Tests;

public class RequestTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string Url = "/api/requests";
    private const string AdminUrl = "/api/admin/requests";
    private readonly HttpClient _public = factory.NewClient();

    private static object Body(
        string? description = "Sokak lambası üç gündür yanmıyor.", string? category = "lighting",
        string? phone = "0500 000 00 01", byte[]? photo = null) => new
        {
            category, description, neighborhood = "Abide Mahallesi", locationNote = "Okul karşısı",
            fullName = " ", phone, photo,
        };

    private static byte[] Png()
    {
        using var bitmap = new SKBitmap(20, 10);
        using var data = bitmap.Encode(SKEncodedImageFormat.Png, 100);
        return data.ToArray();
    }

    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    private async Task<string> Create(object body) =>
        (await Json(await _public.PostAsJsonAsync(Url, body))).GetProperty("trackingCode").GetString()!;

    private static async Task<JsonElement> Find(HttpClient staff, string code) =>
        Assert.Single((await Json(await staff.GetAsync($"{AdminUrl}?search={code}"))).GetProperty("items").EnumerateArray());

    [Fact]
    public async Task Citizen_tracks_status_and_reply_without_personal_data()
    {
        var code = await Create(Body());
        Assert.Matches("^BM-[2-9A-Z]{5}-[2-9A-Z]{5}$", code);

        var staff = await factory.SignInAsync(AppRoles.WhiteDesk);
        var id = (await Find(staff, code)).GetProperty("id").GetString();
        var detail = await Json(await staff.GetAsync($"{AdminUrl}/{id}"));
        Assert.Equal("0500 000 00 01", detail.GetProperty("phone").GetString());
        Assert.Equal(JsonValueKind.Null, detail.GetProperty("fullName").ValueKind);
        Assert.False(detail.GetProperty("hasPhoto").GetBoolean());
        Assert.Equal(HttpStatusCode.NotFound, (await staff.GetAsync($"{AdminUrl}/{id}/photo")).StatusCode);

        await Json(await staff.PutAsJsonAsync($"{AdminUrl}/{id}", new { status = "cozuldu", reply = " Lamba değişti. " }));
        // Tiresiz ve küçük harfle yazılan kod da bulunur.
        var tracked = await Json(await _public.GetAsync($"{Url}/{code.Replace("-", "").ToLowerInvariant()}"));
        Assert.Equal("cozuldu", tracked.GetProperty("status").GetString());
        Assert.Equal("Lamba değişti.", tracked.GetProperty("reply").GetString());
        Assert.Equal(
            ["category", "createdAt", "description", "neighborhood", "reply", "status", "trackingCode", "updatedAt"],
            tracked.EnumerateObject().Select(p => p.Name).Order());
    }

    [Fact]
    public async Task Photo_is_only_visible_to_authorized_staff()
    {
        var before = Directory.GetFiles(factory.PrivateUploadsPath);
        var code = await Create(Body(photo: Png()));
        var file = Path.GetFileName(Assert.Single(Directory.GetFiles(factory.PrivateUploadsPath).Except(before)));
        var folder = Path.GetFileName(factory.PrivateUploadsPath);
        foreach (var path in new[] { $"/uploads/{file}", $"/uploads-ozel/{file}", $"/uploads/..%2F{folder}%2F{file}" })
            Assert.False((await _public.GetAsync(path)).IsSuccessStatusCode, path);

        var staff = await factory.SignInAsync(AppRoles.WhiteDesk);
        var summary = await Find(staff, code);
        Assert.True(summary.GetProperty("hasPhoto").GetBoolean());
        var url = $"{AdminUrl}/{summary.GetProperty("id").GetString()}/photo";
        var photo = await staff.GetAsync(url);
        Assert.Equal("image/jpeg", photo.Content.Headers.ContentType!.MediaType);
        Assert.True(photo.Headers.CacheControl!.NoStore);
        using var bitmap = SKBitmap.Decode(await photo.Content.ReadAsByteArrayAsync());
        Assert.Equal((20, 10), (bitmap.Width, bitmap.Height));

        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.GetAsync(url)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden,
            (await (await factory.SignInAsync(AppRoles.Press)).GetAsync(url)).StatusCode);
    }

    [Fact]
    public async Task List_is_filtered_and_paged()
    {
        const string marker = "Sayfalama denemesi";
        await factory.WithDbAsync(async db =>
        {
            db.Requests.AddRange(Enumerable.Range(0, 60).Select(i => new CitizenRequest
            {
                TrackingCode = TrackingCode.Create(), Description = $"{marker} {i}", Neighborhood = "Fatih", Phone = "1",
                Category = i % 2 == 0 ? RequestCategory.Water : RequestCategory.Road,
                Status = i < 5 ? RequestStatus.Inceleniyor : RequestStatus.Alindi,
                CreatedAt = new DateTime(2026, 1, 1, 0, i, 0, DateTimeKind.Utc),
            }));
            await db.SaveChangesAsync();
        });
        var admin = await factory.SignInAsync(AppRoles.Admin);
        async Task<(int Count, int Total, string First)> List(string query)
        {
            var page = await Json(await admin.GetAsync($"{AdminUrl}?search={marker}{query}"));
            var items = page.GetProperty("items");
            return (items.GetArrayLength(), page.GetProperty("total").GetInt32(),
                items[0].GetProperty("description").GetString()!);
        }

        Assert.Equal((50, 60, $"{marker} 59"), await List(""));
        Assert.Equal((10, 60, $"{marker} 9"), await List("&skip=50"));
        Assert.Equal((5, 5, $"{marker} 4"), await List("&status=inceleniyor"));
        Assert.Equal((3, 3, $"{marker} 4"), await List("&status=inceleniyor&category=water"));
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.GetAsync($"{AdminUrl}?status=yok")).StatusCode);
    }

    [Fact]
    public async Task Invalid_requests_are_rejected()
    {
        object[] invalid =
        [
            Body(description: "kısa"), Body(description: null), Body(category: null), Body(category: "yok"),
            Body(phone: "12345"), Body(phone: null), Body(photo: "görsel değil"u8.ToArray()),
        ];
        var before = Directory.GetFiles(factory.PrivateUploadsPath).Length;
        foreach (var body in invalid)
            Assert.Equal(HttpStatusCode.BadRequest, (await _public.PostAsJsonAsync(Url, body)).StatusCode);
        Assert.Equal(before, Directory.GetFiles(factory.PrivateUploadsPath).Length);

        foreach (var code in new[] { "BM-22222-22222", "yok" })
            Assert.Equal(HttpStatusCode.NotFound, (await _public.GetAsync($"{Url}/{code}")).StatusCode);
    }

    [Fact]
    public async Task Rejection_needs_a_reason()
    {
        var staff = await factory.SignInAsync(AppRoles.WhiteDesk);
        var url = $"{AdminUrl}/{(await Find(staff, await Create(Body()))).GetProperty("id").GetString()}";
        Assert.Equal(HttpStatusCode.BadRequest,
            (await staff.PutAsJsonAsync(url, new { status = "reddedildi", reply = " " })).StatusCode);
        await Json(await staff.PutAsJsonAsync(url, new { status = "reddedildi", reply = "Yetki alanımız dışında." }));
    }

    [Fact]
    public async Task Requests_are_closed_to_public_and_press()
    {
        // Açık listeleme ucu yoktur.
        Assert.False((await _public.GetAsync(Url)).IsSuccessStatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.GetAsync(AdminUrl)).StatusCode);
        var press = await factory.SignInAsync(AppRoles.Press);
        Assert.Equal(HttpStatusCode.Forbidden, (await press.GetAsync(AdminUrl)).StatusCode);
    }
}

public class RequestLimitTests(StrictLoginFactory factory) : IClassFixture<StrictLoginFactory>
{
    [Fact]
    public async Task Tracking_codes_cannot_be_guessed_in_bulk()
    {
        var client = factory.NewClient();
        for (var i = 0; i < 2; i++)
            Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync("/api/requests/yok")).StatusCode);
        Assert.Equal(HttpStatusCode.TooManyRequests, (await client.GetAsync("/api/requests/yok")).StatusCode);
    }
}
