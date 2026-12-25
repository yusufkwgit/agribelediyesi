import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;

import '../auth/auth_session.dart';

/// Paneldeki eczane kaydı.
typedef AdminPharmacy = ({String id, Pharmacy details});

/// Bir günün nöbeti. [endsAt] ertesi günün saatidir.
typedef DutyDay = ({
  DateTime date,
  TimeOfDay startsAt,
  TimeOfDay endsAt,
  Set<String> pharmacyIds,
});

/// Eczane kayıtları ve nöbet takvimi. Bir kayıt değişince dinleyicilere haber
/// verir.
class PharmacyRepository extends ChangeNotifier {
  PharmacyRepository(this._session);

  static const String _pharmacies = '/api/admin/pharmacies';
  static const String _days = '/api/admin/duty-days';

  final AuthSession _session;

  Future<List<AdminPharmacy>> fetchAll() async {
    final Object? json = await _session.send('GET', _pharmacies);
    return [
      for (final Object? item in json! as List<dynamic>)
        _pharmacy(item! as Map<String, dynamic>),
    ];
  }

  Future<AdminPharmacy> fetch(String id) async {
    final Object? json = await _session.send('GET', '$_pharmacies/$id');
    return _pharmacy(json! as Map<String, dynamic>);
  }

  /// [id] yoksa yeni eczane oluşturur.
  Future<void> save(Pharmacy item, {String? id}) async {
    await _session.send(
      id == null ? 'POST' : 'PUT',
      id == null ? _pharmacies : '$_pharmacies/$id',
      body: {
        'name': item.name,
        'district': item.district.name,
        'phone': item.phone,
        'address': item.address,
      },
    );
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await _session.send('DELETE', '$_pharmacies/$id');
    notifyListeners();
  }

  /// İki tarih (dahil) arasında nöbeti girilmiş günler.
  Future<List<DutyDay>> fetchDays(DateTime from, DateTime to) async {
    final Object? json = await _session.send(
      'GET',
      _days,
      query: {
        'from': DateFormatter.isoDate(from),
        'to': DateFormatter.isoDate(to),
      },
    );
    return [
      for (final Object? item in json! as List<dynamic>)
        _day(item! as Map<String, dynamic>),
    ];
  }

  /// Eczane seçilmemişse günün nöbeti silinir.
  Future<void> saveDay(DutyDay day) async {
    await _session.send(
      'PUT',
      '$_days/${DateFormatter.isoDate(day.date)}',
      body: {
        'startsAt': '${formatTime(day.startsAt)}:00',
        'endsAt': '${formatTime(day.endsAt)}:00',
        'pharmacyIds': day.pharmacyIds.toList(),
      },
    );
    notifyListeners();
  }

  static AdminPharmacy _pharmacy(Map<String, dynamic> json) =>
      (id: json['id'] as String, details: Pharmacy.fromJson(json));

  static DutyDay _day(Map<String, dynamic> json) => (
        date: DateTime.parse(json['date'] as String),
        startsAt: _time(json['startsAt'] as String),
        endsAt: _time(json['endsAt'] as String),
        pharmacyIds: {
          for (final Object? id in json['pharmacyIds'] as List<dynamic>)
            id! as String,
        },
      );

  static TimeOfDay _time(String value) => TimeOfDay(
        hour: int.parse(value.substring(0, 2)),
        minute: int.parse(value.substring(3, 5)),
      );
}

/// Örnek: `08:00`
String formatTime(TimeOfDay time) =>
    DateFormatter.time(DateTime.utc(2000, 1, 1, time.hour, time.minute));
