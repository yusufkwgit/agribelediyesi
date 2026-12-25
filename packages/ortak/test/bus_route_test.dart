import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('hat okunur, yön ve güne göre ayrılır, aynı biçimde yazılır', () {
    const Map<String, dynamic> json = {
      'code': 'A1',
      'name': 'Merkez - Otogar',
      'startPoint': 'Kent Meydanı',
      'endPoint': 'Otogar',
      'description': null,
      'stops': [
        {
          'name': 'Meydan',
          'direction': 'gidis',
          'latitude': 39.72,
          'longitude': 43,
        },
        {
          'name': 'Otogar',
          'direction': 'donus',
          'latitude': null,
          'longitude': null,
        },
      ],
      'schedules': [
        {
          'direction': 'gidis',
          'dayType': 'haftaIci',
          'departures': ['06:30:00', '07:00:00'],
        },
      ],
    };
    final BusRoute route = BusRoute.fromJson(json);
    expect(route.stopsOf(BusDirection.gidis).single.coordinates, '39.72,43.0');
    expect(route.stopsOf(BusDirection.donus).single.coordinates, isNull);
    expect(
      route.departures(BusDirection.gidis, DayType.haftaIci),
      ['06:30', '07:00'],
    );
    expect(route.departures(BusDirection.gidis, DayType.pazar), isEmpty);
    expect(route.directions, BusDirection.values);
    expect(route.directionTitle(BusDirection.donus), 'Otogar → Kent Meydanı');
    expect(route.toJson(), json);
  });

  test('gün türü haftanın gününden bulunur', () {
    expect(DayType.of(DateTime(2026, 12, 25)), DayType.haftaIci);
    expect(DayType.of(DateTime(2026, 12, 26)), DayType.cumartesi);
    expect(DayType.of(DateTime(2026, 12, 27)), DayType.pazar);
  });
}
