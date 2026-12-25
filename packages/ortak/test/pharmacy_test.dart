import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nöbet Türkiye saatiyle gösterilir ve gece yarısını aşar', () {
    final DutyRoster roster = DutyRoster.fromJson({
      'date': '2026-12-25',
      'startsAt': '2026-12-25T15:00:00Z',
      'endsAt': '2026-12-26T05:00:00Z',
      'pharmacies': [
        {
          'name': 'Aras',
          'district': 'dogubayazit',
          'phone': '1',
          'address': 'x',
        },
      ],
    });
    expect(roster.hours, '18:00 – 08:00');
    expect(roster.pharmacies.single.district, District.dogubayazit);
    expect(roster.isOnDutyAt(DateTime.utc(2026, 12, 25, 17, 59)), isFalse);
    expect(roster.isOnDutyAt(DateTime.utc(2026, 12, 25, 18)), isTrue);
    expect(roster.isOnDutyAt(DateTime.utc(2026, 12, 26, 2)), isTrue);
    expect(roster.isOnDutyAt(DateTime.utc(2026, 12, 26, 8)), isFalse);
  });

  test('girilmemiş nöbetin saati yoktur', () {
    final DutyRoster roster = DutyRoster.fromJson({
      'date': '2026-12-25',
      'startsAt': null,
      'endsAt': null,
      'pharmacies': <dynamic>[],
    });
    expect(roster.hours, isNull);
    expect(roster.isOnDutyAt(TurkeyTime.now()), isFalse);
  });
}
