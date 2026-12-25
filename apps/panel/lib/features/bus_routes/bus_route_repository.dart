import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';

import '../auth/auth_session.dart';

/// Paneldeki hat satırı.
typedef AdminBusRouteSummary = ({
  String id,
  String code,
  String name,
  String startPoint,
  String endPoint,
  bool isActive,
  int sortOrder,
  int stopCount,
  int departureCount,
});

/// Panelin düzenlediği hat; vatandaşın görmediği ayarları da içerir.
typedef AdminBusRoute = ({BusRoute details, bool isActive, int sortOrder});

/// Otobüs hatları. Bir hat değişince dinleyicilere haber verir.
class BusRouteRepository extends ChangeNotifier {
  BusRouteRepository(this._session);

  static const String _path = '/api/admin/bus-routes';

  final AuthSession _session;

  Future<List<AdminBusRouteSummary>> fetchAll() async {
    final Object? json = await _session.send('GET', _path);
    return [
      for (final Object? item in json! as List<dynamic>)
        _summary(item! as Map<String, dynamic>),
    ];
  }

  Future<AdminBusRoute> fetch(String id) async {
    final Map<String, dynamic> json =
        await _session.send('GET', '$_path/$id') as Map<String, dynamic>;
    return (
      details: BusRoute.fromJson(json),
      isActive: json['isActive'] as bool,
      sortOrder: json['sortOrder'] as int,
    );
  }

  /// [id] yoksa yeni hat oluşturur.
  Future<void> save(AdminBusRoute route, {String? id}) async {
    await _session.send(
      id == null ? 'POST' : 'PUT',
      id == null ? _path : '$_path/$id',
      body: {
        ...route.details.toJson(),
        'isActive': route.isActive,
        'sortOrder': route.sortOrder,
      },
    );
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await _session.send('DELETE', '$_path/$id');
    notifyListeners();
  }

  static AdminBusRouteSummary _summary(Map<String, dynamic> json) => (
        id: json['id'] as String,
        code: json['code'] as String,
        name: json['name'] as String,
        startPoint: json['startPoint'] as String,
        endPoint: json['endPoint'] as String,
        isActive: json['isActive'] as bool,
        sortOrder: json['sortOrder'] as int,
        stopCount: json['stopCount'] as int,
        departureCount: json['departureCount'] as int,
      );
}
