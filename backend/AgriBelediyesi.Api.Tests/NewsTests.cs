using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using AgriBelediyesi.Api.Data;
using SkiaSharp;

namespace AgriBelediyesi.Api.Tests;

public class NewsTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string AdminUrl = "/api/admin/news";
    private readonly HttpClient _public = factory.NewClient();

    private static object Body(string? imageUrl = null, bool published = true, string category = "parks") =>
        new { title = "Park açılışı", summary = "Özet", content = "Metin", category, imageUrl, isPublished = published };

    private static byte[] Image(int width, int height, SKEncodedImageFormat format = SKEncodedImageFormat.Jpeg)
    {
        using var bitmap = new SKBitmap(width, height);
        using (var canvas = new SKCanvas(bitmap))
        {
            canvas.Clear(SKColors.Blue);
            canvas.DrawRect(0, 0, width / 2f, height, new SKPaint { Color = SKColors.Red });
        }

        using var data = bitmap.Encode(format, 95);
        return data.ToArray();
    }

    /// <summary>JPEG'e "90° döndür" diyen bir EXIF bölümü ekler.</summary>
    private static byte[] WithRotationExif(byte[] jpeg)
    {
        byte[] exif =
        [
            0xFF, 0xE1, 0x00, 0x22, .. "Exif\0\0"u8, .. "MM"u8, 0x00, 0x2A, 0x00, 0x00, 0x00, 0x08,
            0x00, 0x01, 0x01, 0x12, 0x00, 0x03, 0x00, 0x00, 0x00, 0x01, 0x00, 0x06, 0x00, 0x00,
            0x00, 0x00, 0x00, 0x00,
        ];
        return [.. jpeg[..2], .. exif, .. jpeg[2..]];
    }

    private static Task<HttpResponseMessage> Upload(HttpClient client, byte[] bytes)
    {
        var content = new ByteArrayContent(bytes);
        content.Headers.ContentType = new MediaTypeHeaderValue("application/octet-stream");
        return client.PostAsync("/api/admin/images", content);
    }

    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    private static async Task<string> UploadedUrl(HttpClient client, byte[] bytes) =>
        (await Json(await Upload(client, bytes))).GetProperty("imageUrl").GetString()!;

    [Fact]
    public async Task Published_news_is_public_with_image_and_draft_is_not()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var url = await UploadedUrl(press, Image(40, 20));
        var id = (await Json(await press.PostAsJsonAsync(AdminUrl, Body(url)))).GetProperty("id").GetString();

        var detail = await Json(await _public.GetAsync($"/api/news/{id}"));
        Assert.Equal("parks", detail.GetProperty("category").GetString());
        Assert.Equal(url, detail.GetProperty("imageUrl").GetString());
        var image = await _public.GetAsync(url);
        Assert.Equal("image/jpeg", image.Content.Headers.ContentType!.MediaType);

        await Json(await press.PutAsJsonAsync($"{AdminUrl}/{id}", Body(url, published: false)));
        Assert.Equal(HttpStatusCode.NotFound, (await _public.GetAsync($"/api/news/{id}")).StatusCode);
        Assert.DoesNotContain((await Json(await _public.GetAsync("/api/news"))).EnumerateArray(),
            n => n.GetProperty("id").GetString() == id);
    }

    [Fact]
    public async Task Upload_is_rotated_resized_and_loses_metadata()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var url = await UploadedUrl(press, WithRotationExif(Image(3200, 1600)));
        var bytes = await _public.GetByteArrayAsync(url);

        Assert.DoesNotContain("Exif", Encoding.Latin1.GetString(bytes));
        using var result = SKBitmap.Decode(bytes);
        Assert.Equal((800, 1600), (result.Width, result.Height));
        // Soldaki kırmızı yarı, saat yönünde dönünce üste gelir.
        Assert.True(result.GetPixel(400, 200).Red > 200);
        Assert.True(result.GetPixel(400, 1400).Blue > 200);
    }

    [Fact]
    public async Task Replaced_and_deleted_images_are_removed_from_disk()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var first = await UploadedUrl(press, Image(10, 10, SKEncodedImageFormat.Png));
        var second = await UploadedUrl(press, Image(10, 10, SKEncodedImageFormat.Webp));
        var id = (await Json(await press.PostAsJsonAsync(AdminUrl, Body(first)))).GetProperty("id").GetString();

        await Json(await press.PutAsJsonAsync($"{AdminUrl}/{id}", Body(second)));
        Assert.False((await _public.GetAsync(first)).IsSuccessStatusCode);
        Assert.Equal(HttpStatusCode.OK, (await _public.GetAsync(second)).StatusCode);

        Assert.Equal(HttpStatusCode.NoContent, (await press.DeleteAsync($"{AdminUrl}/{id}")).StatusCode);
        Assert.False((await _public.GetAsync(second)).IsSuccessStatusCode);
    }

    [Fact]
    public async Task Bad_uploads_and_image_addresses_are_rejected()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        Assert.Equal(HttpStatusCode.BadRequest, (await Upload(press, "<script>"u8.ToArray())).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await Upload(press, [])).StatusCode);
        Assert.Equal(HttpStatusCode.RequestEntityTooLarge,
            (await Upload(press, new byte[10 * 1024 * 1024 + 1])).StatusCode);

        string[] addresses =
            ["https://evil.test/a.jpg", "/uploads/../appsettings.json", $"/uploads/{Guid.NewGuid():N}.jpg"];
        foreach (var address in addresses)
            Assert.Equal(HttpStatusCode.BadRequest, (await press.PostAsJsonAsync(AdminUrl, Body(address))).StatusCode);
    }

    [Fact]
    public async Task Only_admin_and_press_can_manage()
    {
        Assert.Equal(HttpStatusCode.Unauthorized, (await _public.PostAsJsonAsync(AdminUrl, Body())).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Upload(_public, Image(1, 1))).StatusCode);
        var whiteDesk = await factory.SignInAsync(AppRoles.WhiteDesk);
        Assert.Equal(HttpStatusCode.Forbidden, (await whiteDesk.GetAsync(AdminUrl)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await Upload(whiteDesk, Image(1, 1))).StatusCode);
    }
}
