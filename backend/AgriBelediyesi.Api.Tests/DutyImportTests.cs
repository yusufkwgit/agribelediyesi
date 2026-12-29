using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using AgriBelediyesi.Api.Data;
using ClosedXML.Excel;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Tests;

public class DutyImportTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string Url = "/api/admin/duty-days/import";
    private static readonly string[] Header = ["Tarih", "Eczane", "İlçe", "Telefon", "Adres", "Başlangıç", "Bitiş"];
    private static int _month;

    /// <summary>Testler aynı veritabanını paylaşır; her test kendi ayını ve eczane adlarını kullanır.</summary>
    private readonly DateOnly _first = new DateOnly(2040, 1, 1).AddMonths(Interlocked.Increment(ref _month));

    private readonly string _name = $"Deva{Guid.NewGuid():N}"[..12];

    private string Day(int day) => _first.AddDays(day - 1).ToString("dd.MM.yyyy");

    private object?[] Row(int day, string name, string? district = "Merkez", object? phone = null) =>
        [Day(day), name, district, phone ?? "0472 215 00 00", "Cumhuriyet Cad. No:1", null, null];

    private static byte[] Sheet(params object?[][] rows) => Sheet(null, rows);

    private static byte[] Sheet(Action<IXLWorksheet>? change, params object?[][] rows)
    {
        using var workbook = new XLWorkbook();
        var sheet = workbook.AddWorksheet();
        foreach (var (row, r) in new[] { Header }.Concat(rows).Select((row, r) => (row, r)))
        {
            for (var c = 0; c < row.Length; c++)
                sheet.Cell(r + 1, c + 1).Value = XLCellValue.FromObject(row[c]);
        }

        change?.Invoke(sheet);
        using var output = new MemoryStream();
        workbook.SaveAs(output);
        return output.ToArray();
    }

    private static Task<HttpResponseMessage> Post(HttpClient client, byte[] file, bool save)
    {
        var content = new ByteArrayContent(file);
        content.Headers.ContentType = new MediaTypeHeaderValue("application/octet-stream");
        return client.PostAsync($"{Url}?save={(save ? "true" : "false")}", content);
    }

    private static async Task<JsonElement> Import(HttpClient client, byte[] file, bool save = true)
    {
        var response = await Post(client, file, save);
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return await response.Content.ReadFromJsonAsync<JsonElement>();
    }

    private async Task<List<string>> Errors(params object?[][] rows) => await Errors(Sheet(rows));

    private async Task<List<string>> Errors(byte[] file)
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var result = await Import(press, file, save: false);
        Assert.Equal(HttpStatusCode.BadRequest, (await Post(press, file, save: true)).StatusCode);
        Assert.Empty(result.GetProperty("days").EnumerateArray());
        return result.GetProperty("errors").EnumerateArray().Select(e => e.GetString()!).ToList();
    }

    private async Task<List<DutyDay>> Days()
    {
        List<DutyDay> days = [];
        await factory.WithDbAsync(async db => days = await db.DutyDays.Include(d => d.Pharmacies)
            .Where(d => d.Date >= _first && d.Date < _first.AddMonths(1)).OrderBy(d => d.Date).ToListAsync());
        return days;
    }

    [Fact]
    public async Task Preview_changes_nothing_and_saving_creates_pharmacies_and_days()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var file = Sheet(Row(1, $"{_name} Eczanesi"), Row(1, $"{_name} Eczanesi", "Doğubayazıt"),
            [Day(2), $"{_name.ToUpperInvariant()} ECZ.", "MERKEZ", null, null, "09:00", "08.30"]);

        var preview = await Import(press, file, save: false);
        Assert.Equal(2, preview.GetProperty("createdPharmacies").GetArrayLength());
        Assert.Empty(await Days());

        var result = await Import(press, file);
        Assert.Equal(_first.ToString("yyyy-MM-dd"), result.GetProperty("month").GetString());
        Assert.Equal(DateTime.DaysInMonth(_first.Year, _first.Month) - 2,
            result.GetProperty("missingDates").GetArrayLength());
        var days = await Days();
        Assert.Equal(2, days.Count);
        Assert.Equal([District.Merkez, District.Dogubayazit], days[0].Pharmacies.Select(p => p.District).Order());
        Assert.Equal(days[0].Pharmacies.Single(p => p.District == District.Merkez).Id,
            Assert.Single(days[1].Pharmacies).Id);
        Assert.Equal((new TimeOnly(9, 0), new TimeOnly(8, 30)), (days[1].StartsAt, days[1].EndsAt));

        // Aynı dosya yeniden yüklenince eczaneler çoğalmaz.
        var again = await Import(press, file);
        Assert.Empty(again.GetProperty("createdPharmacies").EnumerateArray());
        Assert.Empty(again.GetProperty("updatedPharmacies").EnumerateArray());
        Assert.All(again.GetProperty("days").EnumerateArray(), d => Assert.True(d.GetProperty("isReplaced").GetBoolean()));

        await factory.WithDbAsync(async db =>
        {
            var key = _first.ToString("yyyy-MM");
            var logs = await db.AuditLogs.Where(a => a.Action == AuditAction.Imported && a.TargetId == key).ToListAsync();
            Assert.Equal(2, logs.Count);
            Assert.StartsWith("2 gün; eklenen eczaneler: ", logs[0].Detail);
            Assert.Equal("2 gün", logs[1].Detail);
        });
    }

    [Fact]
    public async Task Registered_pharmacy_needs_only_its_name_and_takes_new_details()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        await Import(press, Sheet(Row(1, $"{_name} Eczanesi")));

        // Telefon sayı olarak yazılınca baştaki sıfır düşer; numara yine aynıdır.
        var same = await Import(press, Sheet([Day(2), _name, null, 4722150000, null, null, null]));
        Assert.Empty(same.GetProperty("updatedPharmacies").EnumerateArray());

        var changed = await Import(press, Sheet([Day(3), _name, null, 4722159999, "Yeni Cadde No:5", null, null]));
        Assert.Single(changed.GetProperty("updatedPharmacies").EnumerateArray());
        var days = await Days();
        Assert.Equal(3, days.Count);
        var pharmacy = days.SelectMany(d => d.Pharmacies).DistinctBy(p => p.Id).Single();
        Assert.Equal(($"{_name} Eczanesi", "04722159999", "Yeni Cadde No:5"),
            (pharmacy.Name, pharmacy.Phone, pharmacy.Address));
    }

    [Fact]
    public async Task Only_days_in_the_file_are_replaced()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        await Import(press, Sheet(Row(1, $"{_name}A"), Row(1, $"{_name}B"), Row(2, $"{_name}A")));
        await Import(press, Sheet(Row(1, $"{_name}C")));
        var days = await Days();
        Assert.Equal([$"{_name}C"], days[0].Pharmacies.Select(p => p.Name));
        Assert.Equal([$"{_name}A"], days[1].Pharmacies.Select(p => p.Name));
    }

    [Fact]
    public async Task Common_excel_layouts_are_read()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        var sunday = Enumerable.Range(1, 7).First(d => _first.AddDays(d - 1).DayOfWeek == DayOfWeek.Sunday);
        var file = Sheet(sheet =>
        {
            // Üstte başlık, gerçek tarih ve saat hücreleri, birleştirilmiş gün, gün adı yazılı metin.
            sheet.Cell(2, 1).Value = _first.AddDays(9).ToDateTime(TimeOnly.MinValue);
            sheet.Range(2, 1, 3, 1).Merge();
            sheet.Cell(2, 6).Value = new TimeSpan(19, 30, 0);
            sheet.Cell(4, 1).Value = _first.AddDays(sunday - 1).ToString("d MMMM yyyy dddd", new System.Globalization.CultureInfo("tr-TR"));
            sheet.Row(1).InsertRowsAbove(2);
            sheet.Cell(1, 1).Value = "Ağrı Eczacı Odası Nöbetçi Eczane Listesi";
        }, Row(1, $"{_name}A"), [null, $"{_name}B", "Patnos", "0472 215 00 01", "Cadde", null, null], Row(1, $"{_name}A"));

        await Import(press, file);
        var days = await Days();
        Assert.Equal([sunday, 10], days.Select(d => d.Date.Day));
        Assert.Equal((new TimeOnly(8, 0), new TimeOnly(8, 0)), (days[0].StartsAt, days[0].EndsAt));
        Assert.Equal((new TimeOnly(19, 30), new TimeOnly(8, 0)), (days[1].StartsAt, days[1].EndsAt));
        Assert.Equal(2, days[1].Pharmacies.Count);
    }

    [Fact]
    public async Task Errors_name_the_row_and_nothing_is_saved()
    {
        var errors = await Errors(
            Row(1, _name),
            ["32.01.2040", _name, "Merkez"],
            [Day(2), ""  , "Merkez"],
            Row(3, _name, "Ankara"),
            [Day(4), _name, "Merkez", "yok"],
            [Day(5), _name, "Merkez", null, null, "akşam"],
            [null, _name],
            [Day(6), $"{_name} Yeni", "Merkez"],
            [Day(6), $"{_name} İlçesiz", null, "0472 215 00 00", "Cadde"]);
        Assert.Equal(["3.", "4.", "5.", "6.", "7.", "8.", "9.", "10."], errors.Select(e => e.Split(' ')[0]));
        Assert.Contains("Tarih boş", errors[5]);
        Assert.Contains("telefonunu ve adresini", errors[6]);
        Assert.Contains("ilçesini yazın", errors[7]);
        Assert.Empty(await Days());
        await factory.WithDbAsync(async db => Assert.False(await db.Pharmacies.AnyAsync(p => p.Name.StartsWith(_name))));
    }

    [Fact]
    public async Task Conflicting_rows_are_rejected()
    {
        var other = _first.AddMonths(1).ToString("dd.MM.yyyy");
        Assert.Contains("tek ay", Assert.Single(await Errors(
            Row(1, _name), Row(2, _name), [other, _name, "Merkez", null, null])));
        Assert.Contains("farklı bir telefon", Assert.Single(await Errors(
            Row(1, _name), Row(2, _name, phone: "0472 215 99 99"))));
        Assert.Contains("birden fazla ilçede", Assert.Single(await Errors(
            Row(1, _name), Row(1, _name, "Patnos"), Row(2, _name, null))));
        Assert.Contains("saatler aynı", Assert.Single(await Errors(
            [.. Row(1, _name)[..5], "18:00", "08:00"], [.. Row(1, $"{_name}B")[..5], "19:00", "08:00"])));
        Assert.Contains("ertesi sabah", Assert.Single(await Errors([.. Row(1, _name)[..5], "08:00", "18:00"])));
        Assert.Contains("geçmiş bir aya", Assert.Single(await Errors(
            ["01.02.2020", _name, "Merkez", "0472 215 00 00", "Cadde"])));
    }

    [Fact]
    public async Task Unusable_files_are_explained()
    {
        Assert.Contains(".xlsx", Assert.Single(await Errors("bozuk"u8.ToArray())));
        Assert.Contains("başlıkları bulunamadı", Assert.Single(await Errors(
            Sheet(s => s.Row(1).Clear(), Row(1, _name)))));
        Assert.Contains("satırı yok", Assert.Single(await Errors()));
        Assert.Contains("birden fazla", Assert.Single(await Errors(
            Sheet(s => s.CopyTo("İkinci"), Row(1, _name)))));
        var press = await factory.SignInAsync(AppRoles.Press);
        Assert.Equal(HttpStatusCode.RequestEntityTooLarge,
            (await Post(press, new byte[2 * 1024 * 1024 + 1], save: false)).StatusCode);
    }

    [Fact]
    public async Task Filled_template_can_be_imported()
    {
        var press = await factory.SignInAsync(AppRoles.Press);
        using var workbook = new XLWorkbook(
            new MemoryStream(await press.GetByteArrayAsync($"{Url}-template")));
        var values = Row(1, _name);
        for (var c = 0; c < values.Length; c++)
            workbook.Worksheet(1).Cell(2, c + 1).Value = XLCellValue.FromObject(values[c]);
        using var output = new MemoryStream();
        workbook.SaveAs(output);
        await Import(press, output.ToArray());
        Assert.Equal(_name, Assert.Single(Assert.Single(await Days()).Pharmacies).Name);
    }

    [Fact]
    public async Task Only_content_staff_can_import()
    {
        var file = Sheet(Row(1, _name));
        Assert.Equal(HttpStatusCode.Unauthorized, (await Post(factory.NewClient(), file, save: true)).StatusCode);
        var whiteDesk = await factory.SignInAsync(AppRoles.WhiteDesk);
        Assert.Equal(HttpStatusCode.Forbidden, (await Post(whiteDesk, file, save: true)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await whiteDesk.GetAsync($"{Url}-template")).StatusCode);
    }
}
