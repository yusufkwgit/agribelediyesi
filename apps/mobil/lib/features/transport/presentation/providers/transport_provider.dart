import 'package:agri_ortak/agri_ortak.dart';

import '../../../../shared/providers/loadable_provider.dart';
import '../../data/repositories/bus_route_repository.dart';

/// Hat listesi ve hat aramasının durumu.
class TransportProvider extends LoadableProvider<List<BusRouteSummary>> {
  TransportProvider({required BusRouteRepository busRouteRepository})
      : _busRouteRepository = busRouteRepository;

  final BusRouteRepository _busRouteRepository;
  String _query = '';

  bool get isSearching => SearchText.normalize(_query).isNotEmpty;

  /// Hat numarası, adı, uçları veya durak adı aramayla eşleşen hatlar.
  List<BusRouteSummary> get visibleRoutes {
    final String query = SearchText.normalize(_query);
    return [
      for (final BusRouteSummary route in data ?? const [])
        if (_matches(route, query)) route,
    ];
  }

  void search(String query) {
    if (query == _query) return;
    _query = query;
    notifyListeners();
  }

  static bool _matches(BusRouteSummary route, String query) => [
        '${route.code} ${route.name}',
        route.startPoint,
        route.endPoint,
        ...route.stopNames,
      ].any((text) => SearchText.normalize(text).contains(query));

  @override
  String get loadErrorMessage => 'Otobüs hatları yüklenemedi.';

  @override
  Future<List<BusRouteSummary>> fetch() => _busRouteRepository.fetchRoutes();
}
