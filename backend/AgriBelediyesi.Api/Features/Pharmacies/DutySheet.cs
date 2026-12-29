using System.Globalization;
using System.IO.Compression;
using System.Text.RegularExpressions;
using AgriBelediyesi.Api.Data;
using ClosedXML.Excel;

namespace AgriBelediyesi.Api.Features.Pharmacies;

/// <summary>Tablodaki bir satır: bir günün bir nöbetçisi. Boş bırakılan isteğe bağlı alanlar <c>null</c>.</summary>
public record DutyRow(
    int Number, DateOnly Date, string Name, District? District, string? Phone, string? Address,
    TimeOnly? StartsAt, TimeOnly? EndsAt);

/// <summary>Aylık nöbet tablosu (<c>.xlsx</c>): okuma ve boş şablon.</summary>
public static partial class DutySheet
{
    private const int MaxRows = 3000;
    private const int MaxHeaderRow = 20;
    private const long MaxUnzippedBytes = 50 * 1024 * 1024;
    private static readonly CultureInfo Turkish = CultureInfo.GetCultureInfo("tr-TR");
    private static readonly string[] DateFormats = ["d.M.yyyy", "d/M/yyyy", "d-M-yyyy", "yyyy-M-d", "d MMMM yyyy"];

    private enum Column
    {
        Address,
        Phone,
        District,
        Date,
        StartsAt,
        EndsAt,
        Name,
    }

    /// <summary>
    /// Başlıkta aranan sözcükler. "Nöbetçi Eczane Adresi" ad sütunu sanılmasın diye
    /// eczane adı en son denenir.
    /// </summary>
    private static readonly (Column Column, string[] Words)[] Headers =
    [
        (Column.Address, ["adres"]),
        (Column.Phone, ["telefon", "tel"]),
        (Column.District, ["ilce"]),
        (Column.Date, ["tarih"]),
        (Column.StartsAt, ["baslangic", "baslama"]),
        (Column.EndsAt, ["bitis"]),
        (Column.Name, ["eczane"]),
    ];

    /// <summary>Hatalı satırlar <paramref name="errors"/> listesine yazılır ve dönen satırlarda bulunmaz.</summary>
    public static List<DutyRow> Read(byte[] file, List<string> errors)
    {
        using var workbook = Open(file);
        if (workbook is null)
        {
            errors.Add("Dosya okunamadı. Excel'de “Excel Çalışma Kitabı (.xlsx)” olarak kaydedip yeniden seçin.");
            return [];
        }

        var tables = workbook.Worksheets.Select(FindHeader).OfType<(IXLRow, Dictionary<Column, int>)>().ToList();
        if (tables.Count != 1)
        {
            errors.Add(tables.Count == 0
                ? "Tabloda “Tarih” ve “Eczane” başlıkları bulunamadı. Şablondaki başlıkları kullanın."
                : "Dosyada birden fazla nöbet tablosu var. Yalnızca bir ayın sayfasını bırakın.");
            return [];
        }

        var (header, columns) = tables[0];
        var sheet = header.Worksheet;
        var last = sheet.LastRowUsed()!.RowNumber();
        if (last - header.RowNumber() > MaxRows)
        {
            errors.Add($"Tablo en fazla {MaxRows} satır olabilir.");
            return [];
        }

        List<DutyRow> rows = [];
        for (var number = header.RowNumber() + 1; number <= last; number++)
        {
            var row = sheet.Row(number);
            if (columns.Values.All(c => TextOf(row.Cell(c)).Length == 0)) continue;
            try
            {
                rows.Add(ReadRow(row, columns));
            }
            catch (FormatException error)
            {
                errors.Add($"{number}. satır: {error.Message}");
            }
        }

        if (rows.Count == 0 && errors.Count == 0) errors.Add("Tabloda nöbet satırı yok.");
        return rows;
    }

    /// <summary>Başlıkları yazılı, doldurulmaya hazır tablo.</summary>
    public static byte[] CreateTemplate()
    {
        using var workbook = new XLWorkbook();
        var sheet = workbook.AddWorksheet("Nöbetler");
        (string Title, double Width, string? Format)[] columns =
        [
            ("Tarih", 14, "dd.mm.yyyy"), ("Eczane", 30, "@"), ("İlçe", 16, "@"), ("Telefon", 18, "@"),
            ("Adres", 50, "@"), ("Başlangıç", 12, "hh:mm"), ("Bitiş", 12, "hh:mm"),
        ];
        for (var i = 0; i < columns.Length; i++)
        {
            var column = sheet.Column(i + 1);
            column.Width = columns[i].Width;
            column.Style.NumberFormat.Format = columns[i].Format;
            sheet.Cell(1, i + 1).SetValue(columns[i].Title).Style.Font.SetBold()
                .Fill.SetBackgroundColor(XLColor.FromHtml("#D9E8F5"));
        }

        sheet.SheetView.FreezeRows(1);

        var help = workbook.AddWorksheet("Açıklama");
        help.Column(1).Width = 110;
        string[] lines =
        [
            "Her satıra bir gün ve o gün nöbetçi olan bir eczane yazın. Aynı gün birden fazla eczane varsa her biri ayrı satırdır.",
            "Dosyada tek bir ayın nöbetleri bulunmalıdır.",
            "Zorunlu alanlar: nöbetin başladığı gün ve nöbetçinin adı.",
            "İlçe, telefon ve adres yalnızca panelde kayıtlı olmayan eczaneler için zorunludur. Eczane kendiliğinden kaydedilir.",
            "Kayıtlı eczanenin telefonu veya adresi farklı yazılırsa kaydı tablodakiyle güncellenir.",
            "Saatler boşsa nöbet 18:00 – 08:00 (pazar günü 08:00 – 08:00) sayılır. Resmi tatillerde saatleri yazın.",
            $"İlçeler: {string.Join(", ", DistrictNames.Values)}",
        ];
        for (var i = 0; i < lines.Length; i++) help.Cell(i + 1, 1).SetValue(lines[i]).Style.Alignment.SetWrapText();

        using var output = new MemoryStream();
        workbook.SaveAs(output);
        return output.ToArray();
    }

    /// <summary>
    /// Yazım farklarını yok sayan karşılaştırma metni: büyük/küçük harf, Türkçe harfler, noktalama ve boşluk.
    /// </summary>
    public static string Fold(string text)
    {
        var folded = text.ToLower(Turkish).Select(c => c switch
        {
            'ı' => 'i', 'ş' => 's', 'ğ' => 'g', 'ü' or 'û' => 'u', 'ö' => 'o', 'ç' => 'c', 'â' => 'a', 'î' => 'i',
            _ => char.IsLetterOrDigit(c) ? c : ' ',
        });
        return string.Join(' ', string.Concat(folded).Split(' ', StringSplitOptions.RemoveEmptyEntries));
    }

    private static readonly IReadOnlyDictionary<District, string> DistrictNames = new Dictionary<District, string>
    {
        [District.Merkez] = "Merkez", [District.Diyadin] = "Diyadin", [District.Dogubayazit] = "Doğubayazıt",
        [District.Eleskirt] = "Eleşkirt", [District.Hamur] = "Hamur", [District.Patnos] = "Patnos",
        [District.Taslicay] = "Taşlıçay", [District.Tutak] = "Tutak",
    };

    private static XLWorkbook? Open(byte[] file)
    {
        try
        {
            // Küçük bir dosya açılınca belleği doldurmasın.
            using (var zip = new ZipArchive(new MemoryStream(file)))
            {
                if (zip.Entries.Sum(e => e.Length) > MaxUnzippedBytes) return null;
            }

            return new XLWorkbook(new MemoryStream(file));
        }
        catch (Exception)
        {
            // Kütüphane bozuk dosyada türü belirsiz birçok hata atar; hepsi "dosya okunamadı" demektir.
            return null;
        }
    }

    private static (IXLRow, Dictionary<Column, int>)? FindHeader(IXLWorksheet sheet)
    {
        foreach (var row in sheet.RowsUsed().TakeWhile(r => r.RowNumber() <= MaxHeaderRow))
        {
            Dictionary<Column, int> columns = [];
            foreach (var cell in row.CellsUsed())
            {
                var words = Fold(TextOf(cell)).Split(' ');
                foreach (var (column, prefixes) in Headers)
                {
                    if (!words.Any(w => prefixes.Any(w.StartsWith))) continue;
                    columns.TryAdd(column, cell.Address.ColumnNumber);
                    break;
                }
            }

            if (columns.ContainsKey(Column.Date) && columns.ContainsKey(Column.Name)) return (row, columns);
        }

        return null;
    }

    private static DutyRow ReadRow(IXLRow row, Dictionary<Column, int> columns)
    {
        IXLCell? Cell(Column column) =>
            columns.TryGetValue(column, out var index) ? Merged(row.Cell(index)) : null;

        string? Text(Column column, int maxLength, string label)
        {
            var text = Cell(column) is { } cell ? TextOf(cell) : "";
            if (text.Length > maxLength) throw new FormatException($"{label} en fazla {maxLength} karakter olabilir.");
            return text.Length == 0 ? null : text;
        }

        var date = ReadDate(Cell(Column.Date)!);
        var name = Text(Column.Name, 150, "Eczane adı") ?? throw new FormatException("Eczane adı boş.");
        return new DutyRow(row.RowNumber(), date, name, ReadDistrict(Text(Column.District, 100, "İlçe")),
            ReadPhone(Text(Column.Phone, 100, "Telefon")), Text(Column.Address, 300, "Adres"),
            ReadTime(Cell(Column.StartsAt), "Başlangıç"), ReadTime(Cell(Column.EndsAt), "Bitiş"));
    }

    /// <summary>Birleştirilmiş hücrelerin değeri yalnızca ilkinde durur.</summary>
    private static IXLCell Merged(IXLCell cell) => cell.IsMerged() ? cell.MergedRange().FirstCell() : cell;

    private static XLCellValue ValueOf(IXLCell cell) => cell.HasFormula ? cell.CachedValue : cell.Value;

    private static string TextOf(IXLCell cell)
    {
        var value = ValueOf(cell);
        return value.IsError ? "" : Spaces().Replace(value.ToString(Turkish), " ").Trim();
    }

    private static DateOnly ReadDate(IXLCell cell)
    {
        var value = ValueOf(cell);
        if (value.IsDateTime) return DateOnly.FromDateTime(value.GetDateTime());
        var text = TextOf(cell);
        if (text.Length == 0) throw new FormatException("Tarih boş.");
        // Yanına gün adı yazılmış olabilir: "01.01.2027 Cuma"
        var date = WeekdayName().Replace(text, "").Trim(' ', ',');
        return DateOnly.TryParseExact(date, DateFormats, Turkish, DateTimeStyles.None, out var result)
            ? result
            : throw new FormatException($"“{text}” tarihi okunamadı. Örnek: 05.01.2027");
    }

    private static TimeOnly? ReadTime(IXLCell? cell, string label)
    {
        if (cell is null || TextOf(cell).Length == 0) return null;
        var value = ValueOf(cell);
        if (value.IsUnifiedNumber)
        {
            // Excel saati günün kesri olarak tutar.
            var number = value.GetUnifiedNumber();
            if (number is >= 0 and <= 1 || value.IsDateTime)
            {
                var minutes = (int)Math.Round((number - Math.Floor(number)) * 24 * 60) % (24 * 60);
                return new TimeOnly(minutes / 60, minutes % 60);
            }
        }

        var text = TextOf(cell).Replace('.', ':').Replace(',', ':');
        return TimeOnly.TryParseExact(text, ["H:mm", "H:mm:ss", "H:m"], CultureInfo.InvariantCulture,
            DateTimeStyles.None, out var time)
            ? time
            : throw new FormatException($"{label} saati okunamadı. Örnek: 18:00");
    }

    private static District? ReadDistrict(string? text)
    {
        if (text is null) return null;
        var words = Fold(text).Split(' ');
        var matches = Enum.GetValues<District>().Where(d => words.Contains(d.ToString().ToLowerInvariant())).ToList();
        return matches.Count == 1
            ? matches[0]
            : throw new FormatException($"“{text}” ilçesi tanınmadı.");
    }

    private static string? ReadPhone(string? text)
    {
        if (text is null) return null;
        // Sayı olarak yazılan numaranın başındaki sıfırı Excel siler.
        var phone = TenDigits().IsMatch(text) ? $"0{text}" : text;
        return SavePharmacyRequest.PhonePattern().IsMatch(phone)
            ? phone
            : throw new FormatException($"“{text}” geçerli bir telefon numarası değil.");
    }

    [GeneratedRegex(@"\s+")]
    private static partial Regex Spaces();

    [GeneratedRegex("^[1-9][0-9]{9}$")]
    private static partial Regex TenDigits();

    [GeneratedRegex("(pazartesi|salı|çarşamba|perşembe|cumartesi|cuma|pazar)", RegexOptions.IgnoreCase, "tr-TR")]
    private static partial Regex WeekdayName();
}
