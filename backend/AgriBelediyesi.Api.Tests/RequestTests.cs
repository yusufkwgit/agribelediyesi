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

    private static MultipartFormDataContent Body(
        string? description = "Sokak lambası üç gündür yanmıyor.", string? category = "lighting",
        string? phone = "0500 000 00 01", byte[][]? photos = null, byte[]? video = null) => RequestForm.From(new
        {
            category, description, neighborhood = "Abide Mahallesi", locationNote = "Okul karşısı",
            fullName = " ", phone,
        }, photos, video);

    /// <summary>Oynatılamaz ama MP4 başlığı taşır.</summary>
    private static byte[] Mp4(string brand = "isom") =>
        [0, 0, 0, 24, .. "ftyp"u8, .. System.Text.Encoding.ASCII.GetBytes(brand), .. new byte[1000]];

    private static byte[] Png(int width = 20)
    {
        using var bitmap = new SKBitmap(width, 10);
        using var data = bitmap.Encode(SKEncodedImageFormat.Png, 100);
        return data.ToArray();
    }

    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    private async Task<string> Create(HttpContent body) =>
        (await Json(await _public.PostAsync(Url, body))).GetProperty("trackingCode").GetString()!;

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
        Assert.Equal(0, detail.GetProperty("photos").GetArrayLength());
        Assert.Equal(JsonValueKind.Null, detail.GetProperty("videoUrl").ValueKind);
        Assert.Equal(HttpStatusCode.NotFound,
            (await staff.GetAsync($"{AdminUrl}/{id}/photos/{Guid.NewGuid()}")).StatusCode);

        await Json(await staff.PutAsync($"{AdminUrl}/{id}", RequestForm.From(new { status = "cozuldu", reply = " Lamba değişti. " })));
        // Tiresiz ve küçük harfle yazılan kod da bulunur.
        var tracked = await Json(await _public.GetAsync($"{Url}/{code.Replace("-", "").ToLowerInvariant()}"));
        Assert.Equal("cozuldu", tracked.GetProperty("status").GetString());
        Assert.Equal("Lamba değişti.", tracked.GetProperty("reply").GetString());
        Assert.Equal(
            [
                "afterPhoto", "canRate", "category", "createdAt", "description", "neighborhood", "photos", "rating",
                "reply", "status", "trackingCode", "updatedAt",
            ],
            tracked.EnumerateObject().Select(p => p.Name).Order());
    }

    [Fact]
    public async Task Photos_are_only_visible_to_authorized_staff()
    {
        var before = Directory.GetFiles(factory.PrivateUploadsPath);
        var code = await Create(Body(photos: [Png(20), Png(30), Png(40)]));
        var added = Directory.GetFiles(factory.PrivateUploadsPath).Except(before).ToArray();
        Assert.Equal(3, added.Length);
        var file = Path.GetFileName(added[0]);
        var folder = Path.GetFileName(factory.PrivateUploadsPath);
        foreach (var path in new[] { $"/uploads/{file}", $"/uploads-ozel/{file}", $"/uploads/..%2F{folder}%2F{file}" })
            Assert.False((await _public.GetAsync(path)).IsSuccessStatusCode, path);

        var staff = await factory.SignInAsync(AppRoles.WhiteDesk);
        var summary = await Find(staff, code);
        Assert.True(summary.GetProperty("hasPhoto").GetBoolean());
        Assert.False(summary.GetProperty("hasVideo").GetBoolean());
        var url = $"{AdminUrl}/{summary.GetProperty("id").GetString()}";
        var photos = (await Json(await staff.GetAsync(url))).GetProperty("photos").EnumerateArray()
            .Select(p => $"{url}/photos/{p.GetString()}").ToArray();
        var widths = new List<int>();
        foreach (var photoUrl in photos)
        {
            var photo = await staff.GetAsync(photoUrl);
            Assert.Equal("image/jpeg", photo.Content.Headers.ContentType!.MediaType);
            Assert.True(photo.Headers.CacheControl!.NoStore);
            using var bitmap = SKBitmap.Decode(await photo.Content.ReadAsByteArrayAsync());
            widths.Add(bitmap.Width);
        }

        Assert.Equal([20, 30, 40], widths);
        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.GetAsync(photos[0])).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden,
            (await (await factory.SignInAsync(AppRoles.Press)).GetAsync(photos[0])).StatusCode);
        // Başka talebin adresinden açılamaz.
        var otherId = (await Find(staff, await Create(Body()))).GetProperty("id").GetString();
        Assert.Equal(HttpStatusCode.NotFound,
            (await staff.GetAsync($"{AdminUrl}/{otherId}/photos/{photos[0].Split('/')[^1]}")).StatusCode);
    }

    [Fact]
    public async Task Video_opens_only_with_the_link_given_to_staff()
    {
        var code = await Create(Body(photos: [Png()], video: Mp4()));
        var staff = await factory.SignInAsync(AppRoles.WhiteDesk);
        var summary = await Find(staff, code);
        Assert.True(summary.GetProperty("hasVideo").GetBoolean());
        var detail = await Json(await staff.GetAsync($"{AdminUrl}/{summary.GetProperty("id").GetString()}"));
        Assert.Equal(1, detail.GetProperty("photos").GetArrayLength());
        var url = detail.GetProperty("videoUrl").GetString()!;

        // Tarayıcı oynatıcısı oturum göndermez, videoyu parça parça ister.
        var request = new HttpRequestMessage(HttpMethod.Get, url);
        request.Headers.Range = new(4, 7);
        var part = await _public.SendAsync(request);
        Assert.Equal(HttpStatusCode.PartialContent, part.StatusCode);
        Assert.Equal("video/mp4", part.Content.Headers.ContentType!.MediaType);
        Assert.True(part.Headers.CacheControl!.NoStore);
        Assert.Equal("ftyp", await part.Content.ReadAsStringAsync());
        Assert.Equal(Mp4(), await _public.GetByteArrayAsync(url));

        Assert.Equal(HttpStatusCode.NotFound, (await _public.GetAsync(url[..^3] + "AAA")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await _public.GetAsync("/api/requests/video/yok")).StatusCode);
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
        MultipartFormDataContent[] invalid =
        [
            Body(description: "kısa"), Body(description: null), Body(category: null), Body(category: "yok"),
            Body(phone: "12345"), Body(phone: null), Body(photos: ["görsel değil"u8.ToArray()]),
            // Sonuncusu bozuksa önceki dosyalar da silinir.
            Body(photos: [Png(), "görsel değil"u8.ToArray()]), Body(photos: [Png()], video: "video değil!!"u8.ToArray()),
            Body(photos: [Png()], video: Mp4("heic")), Body(photos: [.. Enumerable.Repeat(Png(), 6)]),
        ];
        var before = Directory.GetFiles(factory.PrivateUploadsPath).Length;
        foreach (var body in invalid)
            Assert.Equal(HttpStatusCode.BadRequest, (await _public.PostAsync(Url, body)).StatusCode);
        Assert.Equal(HttpStatusCode.RequestEntityTooLarge,
            (await _public.PostAsync(Url, Body(photos: [new byte[10 * 1024 * 1024 + 1]]))).StatusCode);
        Assert.Equal(HttpStatusCode.RequestEntityTooLarge,
            (await _public.PostAsync(Url, Body(video: new byte[100 * 1024 * 1024 + 1]))).StatusCode);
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
            (await staff.PutAsync(url, RequestForm.From(new { status = "reddedildi", reply = " " }))).StatusCode);
        await Json(await staff.PutAsync(url, RequestForm.From(new { status = "reddedildi", reply = "Yetki alanımız dışında." })));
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
