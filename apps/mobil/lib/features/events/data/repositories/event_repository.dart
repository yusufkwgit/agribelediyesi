import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/painting.dart';

import '../../../../core/constants/app_constants.dart';

/// Etkinlik verisine erişim sözleşmesi.
abstract interface class EventRepository {
  /// Yaklaşan etkinlikleri yakından uzağa sıralı döndürür.
  Future<List<Event>> fetchUpcoming();

  Future<Event?> findById(String id);
}

/// Etkinlikleri belediye API'sinden okur.
class ApiEventRepository implements EventRepository {
  const ApiEventRepository(this._api);

  static const String _path = '/api/events';

  final ApiClient _api;

  @override
  Future<List<Event>> fetchUpcoming() async {
    final Object? json = await _api.send('GET', _path);
    return [for (final Object? item in json! as List<dynamic>) _parse(item)];
  }

  @override
  Future<Event?> findById(String id) async {
    try {
      return _parse(await _api.send('GET', '$_path/$id'));
    } on ApiException catch (error) {
      if (error.isNotFound) return null;
      rethrow;
    }
  }

  Event _parse(Object? json) => Event.fromJson(
        json! as Map<String, dynamic>,
        baseUrl: _api.baseUrl,
      );
}

/// Testlerde kullanılan örnek etkinlikler.
class MockEventRepository implements EventRepository {
  const MockEventRepository();

  static final List<Event> _items = [
    Event(
      id: '1',
      title: 'Kadına Yönelik Şiddete Karşı Dayanışma Paneli',
      category: EventCategory.panel,
      startsAt: DateTime(2026, 12, 19, 14),
      venue: 'Ağrı Belediyesi Kültür Merkezi',
      image: const AssetImage(AppAssets.eventPanel),
    ),
    Event(
      id: '2',
      title: 'Sivil Toplum Kuruluşlarıyla İstişare Buluşması',
      category: EventCategory.meeting,
      startsAt: DateTime(2026, 12, 21, 10, 30),
      venue: 'Belediye Meclis Salonu',
    ),
    Event(
      id: '3',
      title: 'Çocuklar İçin Kış Masalları Tiyatrosu',
      category: EventCategory.theatre,
      startsAt: DateTime(2026, 12, 24, 13),
      venue: 'Kültür ve Kongre Merkezi',
    ),
    Event(
      id: '4',
      title: 'Ağrı Dağı Kış Fotoğrafçılığı Sergisi',
      category: EventCategory.exhibition,
      startsAt: DateTime(2026, 12, 28, 11),
      venue: 'Kent Meydanı Sergi Salonu',
    ),
  ];

  @override
  Future<List<Event>> fetchUpcoming() async => List.unmodifiable(_items);

  @override
  Future<Event?> findById(String id) async {
    for (final Event item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }
}
