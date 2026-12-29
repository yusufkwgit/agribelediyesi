using System.Globalization;
using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Pharmacies;

/// <summary>
/// Aylık nöbet tablosunu eczane kayıtlarına ve nöbet günlerine uygular. Değişiklikler
/// çağıranın <c>SaveChangesAsync</c> çağrısına kadar yazılmaz; önizlemede hiç yazılmaz.
/// </summary>
public class DutyImporter(AppDbContext db, AuditLogger audit, TimeProvider clock)
{
    private static readonly CultureInfo Turkish = CultureInfo.GetCultureInfo("tr-TR");
    private static readonly TimeOnly Evening = new(18, 0);

    /// <summary>Bir hata bile varsa hiçbir satır uygulanmaz; yarım yüklenen ay fark edilmeyebilir.</summary>
    public async Task<DutyImportResult> ApplyAsync(byte[] file, CancellationToken ct)
    {
        List<string> errors = [];
        var rows = DutySheet.Read(file, errors);
        CheckMonth(rows, errors);
        var hours = ReadHours(rows, errors);
        List<Pharmacy> created = [], updated = [];
        var pharmacies = await MatchPharmaciesAsync(rows, created, updated, errors, ct);
        if (errors.Count > 0) return new DutyImportResult(null, [], [], [], [], errors);

        var month = new DateOnly(rows[0].Date.Year, rows[0].Date.Month, 1);
        var monthEnd = month.AddMonths(1);
        var existing = await db.DutyDays.Include(d => d.Pharmacies)
            .Where(d => d.Date >= month && d.Date < monthEnd).ToDictionaryAsync(d => d.Date, ct);

        List<DutyImportDay> days = [];
        foreach (var group in rows.GroupBy(r => r.Date).OrderBy(g => g.Key))
        {
            var isReplaced = existing.TryGetValue(group.Key, out var day);
            if (day is null) db.DutyDays.Add(day = new DutyDay { Date = group.Key });
            (day.StartsAt, day.EndsAt) = hours[group.Key];
            day.Pharmacies = group.Select(r => pharmacies[r]).Distinct().ToList();
            days.Add(new DutyImportDay(day.Date, day.StartsAt, day.EndsAt,
                day.Pharmacies.Select(p => p.Name).ToList(), isReplaced));
        }

        db.Pharmacies.AddRange(created);
        var missing = Enumerable.Range(0, monthEnd.DayNumber - month.DayNumber).Select(month.AddDays)
            .Except(days.Select(d => d.Date)).ToList();
        AddLog(month, days.Count, created, updated);
        return new DutyImportResult(month, days, missing, created.Select(ToResponse).ToList(),
            updated.Select(ToResponse).ToList(), []);
    }

    private void CheckMonth(List<DutyRow> rows, List<string> errors)
    {
        if (rows.Count == 0) return;
        var months = rows.GroupBy(r => (r.Date.Year, r.Date.Month)).OrderByDescending(g => g.Count()).ToList();
        foreach (var row in months.Skip(1).SelectMany(g => g).OrderBy(r => r.Number))
            errors.Add($"{row.Number}. satır: {row.Date:dd.MM.yyyy} diğer satırların ayında değil. Her dosyada tek ay olmalıdır.");

        var today = TurkeyTime.DateOf(clock.GetUtcNow().UtcDateTime);
        var (year, month) = months[0].Key;
        // Çoğunlukla yanlış yazılmış yıldır.
        if (new DateOnly(year, month, 1).AddMonths(1) <= today)
            errors.Add($"Tablo geçmiş bir aya ait: {MonthName(new DateOnly(year, month, 1))}. Tarihleri kontrol edin.");
    }

    private static Dictionary<DateOnly, (TimeOnly, TimeOnly)> ReadHours(List<DutyRow> rows, List<string> errors)
    {
        Dictionary<DateOnly, (TimeOnly, TimeOnly)> result = [];
        foreach (var day in rows.GroupBy(r => r.Date))
        {
            var starts = day.Select(r => r.StartsAt).OfType<TimeOnly>().Distinct().ToList();
            var ends = day.Select(r => r.EndsAt).OfType<TimeOnly>().Distinct().ToList();
            if (starts.Count > 1 || ends.Count > 1)
            {
                errors.Add($"{day.Key:dd.MM.yyyy}: aynı günün bütün eczanelerinde saatler aynı olmalıdır.");
                continue;
            }

            // Pazar günü eczaneler kapalı olduğundan nöbet sabah başlar.
            var start = starts.Count == 1 ? starts[0]
                : day.Key.DayOfWeek == DayOfWeek.Sunday ? DutyDay.DefaultEnd : Evening;
            var end = ends.Count == 1 ? ends[0] : DutyDay.DefaultEnd;
            if (end > start)
                errors.Add($"{day.Key:dd.MM.yyyy}: nöbet ertesi sabah biter; bitiş saati başlangıçtan geç olamaz.");
            result[day.Key] = (start, end);
        }

        return result;
    }

    /// <summary>
    /// Satırları eczane kayıtlarıyla eşler. Aynı adlı eczane başka ilçede de olabileceğinden
    /// ilçe yazılmamışsa ad tek bir ilçede geçmelidir.
    /// </summary>
    private async Task<Dictionary<DutyRow, Pharmacy>> MatchPharmaciesAsync(
        List<DutyRow> rows, List<Pharmacy> created, List<Pharmacy> updated, List<string> errors, CancellationToken ct)
    {
        Dictionary<DutyRow, Pharmacy> result = [];
        var registered = (await db.Pharmacies.ToListAsync(ct)).ToLookup(p => KeyOf(p.Name));
        foreach (var sameName in rows.GroupBy(r => KeyOf(r.Name)))
        {
            var districts = registered[sameName.Key].Select(p => p.District)
                .Concat(sameName.Select(r => r.District).OfType<District>()).Distinct().ToList();
            if (districts.Count != 1 && sameName.FirstOrDefault(r => r.District is null) is { } unknown)
            {
                errors.Add($"{unknown.Number}. satır: {unknown.Name} " + (districts.Count == 0
                    ? "kayıtlı değil. Eklenebilmesi için ilçesini yazın."
                    : "adı birden fazla ilçede var. İlçesini yazın."));
                continue;
            }

            foreach (var group in sameName.GroupBy(r => r.District ?? districts[0]))
            {
                var pharmacy = Resolve(group.Key, group.ToList(),
                    registered[sameName.Key].Where(p => p.District == group.Key).ToList());
                if (pharmacy is null) continue;
                foreach (var row in group) result[row] = pharmacy;
            }
        }

        return result;

        Pharmacy? Resolve(District district, List<DutyRow> group, List<Pharmacy> matches)
        {
            var first = group[0];
            if (matches.Count > 1)
            {
                errors.Add($"{first.Number}. satır: {first.Name} aynı ilçede iki kez kayıtlı. Önce fazla kaydı silin.");
                return null;
            }

            var phone = Single(group, r => r.Phone, Digits, "telefon");
            var address = Single(group, r => r.Address, DutySheet.Fold, "adres");
            if (matches.Count == 1)
            {
                var match = matches[0];
                var hasNewPhone = phone is not null && Digits(phone) != Digits(match.Phone);
                var hasNewAddress = address is not null && DutySheet.Fold(address) != DutySheet.Fold(match.Address);
                if (hasNewPhone) match.Phone = phone!;
                if (hasNewAddress) match.Address = address!;
                if (hasNewPhone || hasNewAddress) updated.Add(match);
                return match;
            }

            if (phone is null || address is null)
            {
                errors.Add($"{first.Number}. satır: {first.Name} kayıtlı değil. " +
                    "Eklenebilmesi için telefonunu ve adresini yazın.");
                return null;
            }

            var pharmacy = new Pharmacy { Name = first.Name, District = district, Phone = phone, Address = address };
            created.Add(pharmacy);
            return pharmacy;
        }

        string? Single(
            List<DutyRow> group, Func<DutyRow, string?> field, Func<string, string> normalize, string label)
        {
            var values = group.Where(r => field(r) is not null).DistinctBy(r => normalize(field(r)!)).ToList();
            if (values.Count > 1)
            {
                errors.Add($"{values[1].Number}. satır: {values[1].Name} için {values[0].Number}. satırdakinden " +
                    $"farklı bir {label} yazılmış.");
            }

            return values.Count == 0 ? null : field(values[0]);
        }
    }

    private void AddLog(DateOnly month, int dayCount, List<Pharmacy> created, List<Pharmacy> updated)
    {
        var detail = $"{dayCount} gün";
        if (created.Count > 0) detail += $"; eklenen eczaneler: {Names(created)}";
        if (updated.Count > 0) detail += $"; güncellenen eczaneler: {Names(updated)}";
        audit.Add(AuditAction.Imported, AuditModule.DutyDays, month.ToString("yyyy-MM"), MonthName(month), detail);

        static string Names(List<Pharmacy> items) => string.Join(", ", items.Select(p => p.Name).Order());
    }

    private static string MonthName(DateOnly month) => month.ToString("MMMM yyyy", Turkish);

    /// <summary>"ŞİFA ECZANESİ", "Şifa Ecz." ve "Şifa" aynı eczanedir.</summary>
    private static string KeyOf(string name)
    {
        var words = DutySheet.Fold(name).Split(' ');
        string[] rest = [.. words.Where(w => w is not ("eczanesi" or "eczane" or "ecz"))];
        return string.Join(' ', rest.Length == 0 ? words : rest);
    }

    /// <summary>Ülke kodu ve baştaki sıfır olmadan.</summary>
    private static string Digits(string phone)
    {
        var digits = string.Concat(phone.Where(char.IsAsciiDigit));
        return digits.Length > 10 ? digits[^10..] : digits;
    }

    private static AdminPharmacy ToResponse(Pharmacy p) => new(p.Id, p.Name, p.District, p.Phone, p.Address);
}
