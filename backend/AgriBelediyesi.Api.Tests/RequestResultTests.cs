using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using AgriBelediyesi.Api.Data;
using SkiaSharp;

namespace AgriBelediyesi.Api.Tests;

/// <summary>Çözülen talebin "Öncesi / Sonrası" fotoğrafları ve memnuniyet puanı.</summary>
public class RequestResultTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string Url = "/api/requests";
    private readonly HttpClient _public = factory.NewClient();

    private static byte[] Png(int width)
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

    private static async Task<int> WidthOf(HttpResponseMessage response)
    {
        Assert.Equal("image/jpeg", response.Content.Headers.ContentType!.MediaType);
        Assert.True(response.Headers.CacheControl!.NoStore);
        using var bitmap = SKBitmap.Decode(await response.Content.ReadAsByteArrayAsync());
        return bitmap.Width;
    }

    private static async Task<string> Submit(HttpClient client, params byte[][] photos) =>
        (await Json(await client.PostAsync(Url, RequestForm.From(new
        {
            category = "road", description = "Kaldırım taşları kırık.", neighborhood = "Abide", phone = "05000000001",
        }, photos)))).GetProperty("trackingCode").GetString()!;

    private static async Task<string> AdminUrl(HttpClient staff, string code) =>
        $"/api/admin/requests/{(await Json(await staff.GetAsync($"/api/admin/requests?search={code}")))
            .GetProperty("items")[0].GetProperty("id").GetString()}";

    private static Task<HttpResponseMessage> Update(
        HttpClient staff, string url, string status, byte[]? afterPhoto = null, bool removeAfterPhoto = false) =>
        staff.PutAsync(url, RequestForm.From(new { status, removeAfterPhoto }, afterPhoto: afterPhoto));

    private static Task<HttpResponseMessage> Rate(HttpClient client, string code, int? rating) =>
        client.PostAsJsonAsync($"{Url}/{code}/rating", new { rating });

    [Fact]
    public async Task Owner_sees_both_photos_and_code_holders_only_the_after_photo()
    {
        var owner = await factory.SignInCitizenAsync();
        var other = await factory.SignInCitizenAsync();
        var staff = await factory.SignInAsync(AppRoles.WhiteDesk);
        var code = await Submit(owner, Png(20), Png(30));
        var adminUrl = await AdminUrl(staff, code);
        var saved = await Json(await Update(staff, adminUrl, "cozuldu", Png(40)));
        Assert.Equal(2, saved.GetProperty("photos").GetArrayLength());
        var after = saved.GetProperty("afterPhoto").GetString()!;
        Assert.Equal(40, await WidthOf(await staff.GetAsync($"{adminUrl}/photos/{after}")));

        var mine = Assert.Single((await Json(await owner.GetAsync("/api/citizen/requests"))).EnumerateArray());
        var tracked = await Json(await owner.GetAsync($"{Url}/{code}"));
        Assert.Equal(mine.ToString(), tracked.ToString());
        var before = tracked.GetProperty("photos").EnumerateArray().Select(p => p.GetString()!).ToArray();
        Assert.Equal(after, tracked.GetProperty("afterPhoto").GetString());
        var widths = new List<int>();
        foreach (var photo in before.Append(after))
            widths.Add(await WidthOf(await owner.GetAsync($"{Url}/{code}/photos/{photo}")));
        Assert.Equal([20, 30, 40], widths);

        // Takip kodu paylaşılsa da vatandaşın fotoğrafları açılmaz.
        foreach (var client in new[] { _public, other, staff })
        {
            var seen = await Json(await client.GetAsync($"{Url}/{code}"));
            Assert.Equal(0, seen.GetProperty("photos").GetArrayLength());
            Assert.Equal(after, seen.GetProperty("afterPhoto").GetString());
            Assert.Equal(HttpStatusCode.NotFound,
                (await client.GetAsync($"{Url}/{code}/photos/{before[0]}")).StatusCode);
            Assert.Equal(40, await WidthOf(await client.GetAsync($"{Url}/{code}/photos/{after}")));
        }

        // Fotoğraf yalnızca kendi talebinin koduyla açılır.
        var otherCode = await Submit(owner);
        Assert.Equal(HttpStatusCode.NotFound,
            (await owner.GetAsync($"{Url}/{otherCode}/photos/{after}")).StatusCode);

        // Talep yeniden incelemeye alınırsa sonuç fotoğrafı vatandaşa gösterilmez, personelde kalır.
        var reopened = await Json(await Update(staff, adminUrl, "inceleniyor"));
        Assert.Equal(after, reopened.GetProperty("afterPhoto").GetString());
        Assert.Equal(JsonValueKind.Null,
            (await Json(await owner.GetAsync($"{Url}/{code}"))).GetProperty("afterPhoto").ValueKind);
        Assert.Equal(HttpStatusCode.NotFound, (await owner.GetAsync($"{Url}/{code}/photos/{after}")).StatusCode);
    }

    [Fact]
    public async Task After_photo_is_replaced_removed_and_validated()
    {
        var staff = await factory.SignInAsync(AppRoles.WhiteDesk);
        var url = await AdminUrl(staff, await Submit(_public));
        var before = Directory.GetFiles(factory.PrivateUploadsPath);
        string[] Added() => [.. Directory.GetFiles(factory.PrivateUploadsPath).Except(before)];

        foreach (var (status, photo, expected) in new[]
                 {
                     ("inceleniyor", Png(20), HttpStatusCode.BadRequest),
                     ("cozuldu", "görsel değil"u8.ToArray(), HttpStatusCode.BadRequest),
                     ("cozuldu", new byte[10 * 1024 * 1024 + 1], HttpStatusCode.RequestEntityTooLarge),
                 })
        {
            Assert.Equal(expected, (await Update(staff, url, status, photo)).StatusCode);
        }

        Assert.Empty(Added());
        Assert.Equal("alindi", (await Json(await staff.GetAsync(url))).GetProperty("status").GetString());

        await Json(await Update(staff, url, "cozuldu", Png(20)));
        var first = Assert.Single(Added());
        await Json(await Update(staff, url, "cozuldu", Png(30)));
        var second = Assert.Single(Added());
        Assert.NotEqual(first, second);
        // Fotoğrafa değinmeyen güncelleme onu silmez.
        Assert.NotEqual(JsonValueKind.Null,
            (await Json(await Update(staff, url, "cozuldu"))).GetProperty("afterPhoto").ValueKind);
        Assert.Equal(JsonValueKind.Null, (await Json(await Update(staff, url, "cozuldu", removeAfterPhoto: true)))
            .GetProperty("afterPhoto").ValueKind);
        Assert.Empty(Added());

        var press = await factory.SignInAsync(AppRoles.Press);
        Assert.Equal(HttpStatusCode.Forbidden, (await Update(press, url, "cozuldu", Png(20))).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Update(_public, url, "cozuldu", Png(20))).StatusCode);
        Assert.Empty(Added());
    }

    [Fact]
    public async Task Solved_request_is_rated_once_by_its_owner()
    {
        var owner = await factory.SignInCitizenAsync();
        var staff = await factory.SignInAsync(AppRoles.WhiteDesk);
        var code = await Submit(owner);
        var adminUrl = await AdminUrl(staff, code);
        Assert.False((await Json(await owner.GetAsync($"{Url}/{code}"))).GetProperty("canRate").GetBoolean());
        Assert.Equal(HttpStatusCode.Conflict, (await Rate(owner, code, 5)).StatusCode);

        await Json(await Update(staff, adminUrl, "cozuldu"));
        Assert.True((await Json(await owner.GetAsync($"{Url}/{code}"))).GetProperty("canRate").GetBoolean());
        foreach (var invalid in new int?[] { 0, 6, null })
            Assert.Equal(HttpStatusCode.BadRequest, (await Rate(owner, code, invalid)).StatusCode);
        // Hesapla gönderilen talebi kodu bilen başkası puanlayamaz.
        foreach (var client in new[] { _public, await factory.SignInCitizenAsync(), staff })
        {
            Assert.False((await Json(await client.GetAsync($"{Url}/{code}"))).GetProperty("canRate").GetBoolean());
            Assert.Equal(HttpStatusCode.Forbidden, (await Rate(client, code, 1)).StatusCode);
        }

        // Aynı anda gelen isteklerden yalnızca biri sayılır.
        var statuses = (await Task.WhenAll(Enumerable.Range(0, 5).Select(_ => Rate(owner, code, 4))))
            .Select(r => r.StatusCode).ToList();
        Assert.Equal(1, statuses.Count(s => s == HttpStatusCode.OK));
        Assert.Equal(4, statuses.Count(s => s == HttpStatusCode.Conflict));

        var tracked = await Json(await owner.GetAsync($"{Url}/{code}"));
        Assert.Equal((4, false), (tracked.GetProperty("rating").GetInt32(), tracked.GetProperty("canRate").GetBoolean()));
        Assert.Equal(JsonValueKind.Null,
            (await Json(await _public.GetAsync($"{Url}/{code}"))).GetProperty("rating").ValueKind);
        // Personel puanı görür ama değiştiremez.
        var updated = await Json(await staff.PutAsync(adminUrl,
            RequestForm.From(new { status = "cozuldu", reply = "Tamamlandı.", rating = 1 })));
        Assert.Equal(4, updated.GetProperty("rating").GetInt32());
    }

    [Fact]
    public async Task Guest_request_is_rated_with_its_code()
    {
        var staff = await factory.SignInAsync(AppRoles.WhiteDesk);
        var code = await Submit(_public, Png(20));
        await Json(await Update(staff, await AdminUrl(staff, code), "cozuldu"));

        var expired = factory.NewClient();
        expired.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", "gecersiz");
        Assert.Equal(HttpStatusCode.Unauthorized, (await expired.GetAsync($"{Url}/{code}")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Rate(expired, code, 5)).StatusCode);

        var rated = await Json(await Rate(_public, code, 5));
        Assert.Equal((5, false, 0), (rated.GetProperty("rating").GetInt32(), rated.GetProperty("canRate").GetBoolean(),
            rated.GetProperty("photos").GetArrayLength()));
        Assert.Equal(HttpStatusCode.Conflict, (await Rate(_public, code, 1)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Rate(_public, "BM-22222-22222", 5)).StatusCode);
    }
}
