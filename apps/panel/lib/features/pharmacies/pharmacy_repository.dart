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

/// Excel'den okunan bir gün. [isReplaced] ise kayıtlı nöbetin yerine geçer.
typedef DutyImportDay = ({
  DateTime date,
  String hours,
  List<String> pharmacies,
  bool isReplaced,
});

/// Aylık tablonun önizlemesi veya kaydedilmiş hâli. Hata varsa yalnızca
/// [errors] doludur.
typedef DutyImport = ({
  DateTime? month,
  List<DutyImportDay> days,
  List<DateTime> missingDates,
  List<Pharmacy> createdPharmacies,
  List<Pharmacy> updatedPharmacies,
  List<String> errors,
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

  /// Doldurulacak boş Excel tablosu.
  Future<Uint8List> fetchTemplate() =>
      _session.fetchBytes('$_days/import-template');

  /// Tablonun neyi değiştireceğini kaydetmeden döndürür.
  Future<DutyImport> previewSheet(Uint8List bytes) =>
      _import(bytes, isSaved: false);

  Future<DutyImport> saveSheet(Uint8List bytes) async {
    final DutyImport result = await _import(bytes, isSaved: true);
    notifyListeners();
    return result;
  }

  Future<DutyImport> _import(Uint8List bytes, {required bool isSaved}) async {
    final Map<String, dynamic> json = await _session.send(
      'POST',
      '$_days/import',
      query: {'save': '$isSaved'},
      body: bytes,
    ) as Map<String, dynamic>;
    final String? month = json['month'] as String?;
    List<T> list<T>(String key, T Function(Object? item) parse) =>
        [for (final Object? item in json[key] as List<dynamic>) parse(item)];
    Pharmacy pharmacy(Object? item) =>
        Pharmacy.fromJson(item! as Map<String, dynamic>);
    return (
      month: month == null ? null : DateTime.parse(month),
      days: list('days', (item) => _importDay(item! as Map<String, dynamic>)),
      missingDates:
          list('missingDates', (item) => DateTime.parse(item! as String)),
      createdPharmacies: list('createdPharmacies', pharmacy),
      updatedPharmacies: list('updatedPharmacies', pharmacy),
      errors: list('errors', (item) => item! as String),
    );
  }

  static DutyImportDay _importDay(Map<String, dynamic> json) => (
        date: DateTime.parse(json['date'] as String),
        hours: '${formatTime(_time(json['startsAt'] as String))} – '
            '${formatTime(_time(json['endsAt'] as String))}',
        pharmacies: [
          for (final Object? name in json['pharmacies'] as List<dynamic>)
            name! as String,
        ],
        isReplaced: json['isReplaced'] as bool,
      );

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
