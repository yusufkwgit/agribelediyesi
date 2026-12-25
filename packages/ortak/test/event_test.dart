import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('etkinlik saati Türkiye saatine çevrilir ve geri gönderilir', () {
    final Event event = Event.fromJson(
      {
        'id': '1',
        'title': 'Konser',
        'category': 'concert',
        'venue': 'Meydan',
        'imageUrl': null,
        'startsAt': '2026-12-31T21:30:00Z',
        'endsAt': null,
      },
      baseUrl: Uri.parse('http://api.test'),
    );
    expect(DateFormatter.dateTime(event.startsAt), '01 Ocak 2027 · 00:30');
    expect(TurkeyTime.toApi(event.startsAt), '2026-12-31T21:30:00.000Z');
    // Tarih seçiciden gelen, cihaz saatli değer de aynı sonucu verir.
    expect(
      TurkeyTime.toApi(DateTime(2027, 1, 1, 0, 30)),
      '2026-12-31T21:30:00.000Z',
    );
  });

  test('zaman aralığı aynı günde kısaltılır', () {
    final DateTime start = DateTime(2026, 12, 24, 14);
    expect(DateFormatter.range(start, null), '24 Aralık 2026 · 14:00');
    expect(
      DateFormatter.range(start, DateTime(2026, 12, 24, 16, 30)),
      '24 Aralık 2026 · 14:00 – 16:30',
    );
    expect(
      DateFormatter.range(start, DateTime(2026, 12, 26, 18)),
      '24 Aralık 2026 · 14:00 – 26 Aralık 2026 · 18:00',
    );
  });
}
