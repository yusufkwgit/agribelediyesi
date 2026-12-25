import 'package:agri_ortak/agri_ortak.dart';

/// Otobüs hatları veri kaynağı.
abstract interface class BusRouteRepository {
  /// Aktif hatlar, belediyenin belirlediği sırayla.
  Future<List<BusRouteSummary>> fetchRoutes();

  /// Hat silinmiş veya pasife alınmışsa `null` döner.
  Future<BusRoute?> fetchRoute(String id);
}

/// Otobüs hatlarını belediye API'sinden okur.
class ApiBusRouteRepository implements BusRouteRepository {
  const ApiBusRouteRepository(this._api);

  static const String _path = '/api/bus-routes';

  final ApiClient _api;

  @override
  Future<List<BusRouteSummary>> fetchRoutes() async {
    final Object? json = await _api.send('GET', _path);
    return [
      for (final Object? item in json! as List<dynamic>)
        BusRouteSummary.fromJson(item! as Map<String, dynamic>),
    ];
  }

  @override
  Future<BusRoute?> fetchRoute(String id) async {
    try {
      final Object? json = await _api.send('GET', '$_path/$id');
      return BusRoute.fromJson(json! as Map<String, dynamic>);
    } on ApiException catch (error) {
      if (error.isNotFound) return null;
      rethrow;
    }
  }
}

/// Testlerde kullanılan uydurma hatlar.
class MockBusRouteRepository implements BusRouteRepository {
  const MockBusRouteRepository();

  static const Map<String, BusRoute> _routes = {
    'a1': BusRoute(
      code: 'A1',
      name: 'Merkez - Otogar',
      startPoint: 'Kent Meydanı',
      endPoint: 'Otogar',
      description: 'Resmî tatillerde pazar saatleri geçerlidir.',
      stops: [
        BusStop(
          name: 'Kent Meydanı',
          direction: BusDirection.gidis,
          latitude: 39.72,
          longitude: 43.05,
        ),
        BusStop(name: 'Sanayi Kavşağı', direction: BusDirection.gidis),
        BusStop(name: 'Otogar', direction: BusDirection.gidis),
        BusStop(name: 'Otogar', direction: BusDirection.donus),
        BusStop(name: 'Kent Meydanı', direction: BusDirection.donus),
      ],
      schedules: {
        (BusDirection.gidis, DayType.haftaIci): ['06:30', '06:50'],
        (BusDirection.gidis, DayType.cumartesi): ['07:00'],
        (BusDirection.donus, DayType.haftaIci): ['07:10'],
      },
    ),
    'a5': BusRoute(
      code: 'A5',
      name: 'Merkez - Havalimanı',
      startPoint: 'Valilik',
      endPoint: 'Havalimanı',
      description: null,
      stops: [],
      schedules: {},
    ),
  };

  @override
  Future<List<BusRouteSummary>> fetchRoutes() async => [
        for (final MapEntry(key: id, value: route) in _routes.entries)
          BusRouteSummary(
            id: id,
            code: route.code,
            name: route.name,
            startPoint: route.startPoint,
            endPoint: route.endPoint,
            stopNames: {for (final stop in route.stops) stop.name}.toList(),
          ),
      ];

  @override
  Future<BusRoute?> fetchRoute(String id) async => _routes[id];
}
