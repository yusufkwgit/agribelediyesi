import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';

import '../auth/auth_session.dart';

/// Mahalle ve varsa yol durumu; [isExpired] ise vatandaşa artık gösterilmez.
typedef AdminRoad = ({String neighborhood, RoadStatus? road, bool isExpired});

/// Mahalle durumu yönetimi. Bir kayıt değişince dinleyicilere haber verir.
class NeighborhoodRepository extends ChangeNotifier {
  NeighborhoodRepository(this._session);

  static const String _roads = '/api/admin/neighborhoods/roads';
  static const String _notices = '/api/admin/neighborhoods/notices';

  final AuthSession _session;

  /// Bütün mahalleler, durumu girilmemiş olanlarla birlikte.
  Future<List<AdminRoad>> fetchRoads() async {
    final Object? json = await _session.send('GET', _roads);
    return [
      for (final dynamic item in json! as List<dynamic>)
        (
          neighborhood: item['neighborhood'] as String,
          road: item['road'] == null
              ? null
              : RoadStatus.fromJson(item['road'] as Map<String, dynamic>),
          isExpired: item['isExpired'] as bool,
        ),
    ];
  }

  /// [state] yoksa mahallelerin durumu kaldırılır.
  Future<void> saveRoads(
    Iterable<String> neighborhoods, {
    RoadState? state,
    String? note,
  }) async {
    await _session.send(
      'PUT',
      _roads,
      body: {
        'neighborhoods': neighborhoods.toList(),
        'state': state?.name,
        'note': note,
      },
    );
    notifyListeners();
  }

  /// En yeni başlayan öncedir; bitenler de döner.
  Future<List<NeighborhoodNotice>> fetchNotices() async {
    final Object? json = await _session.send('GET', _notices);
    return [
      for (final Object? item in json! as List<dynamic>)
        NeighborhoodNotice.fromJson(item! as Map<String, dynamic>),
    ];
  }

  Future<NeighborhoodNotice> fetchNotice(String id) async {
    final Object? json = await _session.send('GET', '$_notices/$id');
    return NeighborhoodNotice.fromJson(json! as Map<String, dynamic>);
  }

  /// [id] yoksa yeni kayıt oluşturur.
  Future<void> saveNotice({
    String? id,
    required NoticeKind kind,
    required String message,
    required bool isCityWide,
    required Iterable<String> neighborhoods,
    required DateTime startsAt,
    required DateTime endsAt,
  }) async {
    await _session.send(
      id == null ? 'POST' : 'PUT',
      id == null ? _notices : '$_notices/$id',
      body: {
        'kind': kind.name,
        'message': message,
        'isCityWide': isCityWide,
        'neighborhoods': isCityWide ? const [] : neighborhoods.toList(),
        'startsAt': TurkeyTime.toApi(startsAt),
        'endsAt': TurkeyTime.toApi(endsAt),
      },
    );
    notifyListeners();
  }

  Future<void> deleteNotice(String id) async {
    await _session.send('DELETE', '$_notices/$id');
    notifyListeners();
  }
}
