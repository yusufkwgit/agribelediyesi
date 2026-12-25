import 'package:agri_ortak/agri_ortak.dart';

import '../../../../shared/providers/loadable_provider.dart';
import '../../data/repositories/bus_route_repository.dart';

/// Hat detay ekranının durumu; bugünün gün türü seçili açılır.
class BusLineProvider extends LoadableProvider<BusRoute> {
  BusLineProvider({
    required BusRouteRepository busRouteRepository,
    required this.lineId,
  }) : _busRouteRepository = busRouteRepository;

  final BusRouteRepository _busRouteRepository;
  final String lineId;

  BusDirection _direction = BusDirection.gidis;
  DayType _day = DayType.of(TurkeyTime.now());
  bool _isMissing = false;

  DayType get day => _day;

  /// Gösterilen yön; hatta yalnızca bir yön girilmişse odur.
  BusDirection get direction {
    final List<BusDirection> available = data?.directions ?? const [];
    return available.isEmpty || available.contains(_direction)
        ? _direction
        : available.first;
  }

  void selectDirection(BusDirection direction) {
    _direction = direction;
    notifyListeners();
  }

  void selectDay(DayType day) {
    _day = day;
    notifyListeners();
  }

  @override
  String get loadErrorMessage =>
      _isMissing ? 'Bu hat artık yayında değil.' : 'Hat bilgisi yüklenemedi.';

  @override
  Future<BusRoute> fetch() async {
    _isMissing = false;
    final BusRoute? route = await _busRouteRepository.fetchRoute(lineId);
    _isMissing = route == null;
    return route ?? (throw Exception('Hat bulunamadı: $lineId'));
  }
}
