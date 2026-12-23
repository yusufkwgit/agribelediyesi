import '../../../../shared/providers/loadable_provider.dart';
import '../../data/models/bus_line.dart';
import '../../data/repositories/transport_repository.dart';

/// Hat detay ekranının durumu.
class BusLineProvider extends LoadableProvider<BusLine> {
  BusLineProvider({
    required TransportRepository transportRepository,
    required this.lineId,
  }) : _transportRepository = transportRepository;

  final TransportRepository _transportRepository;
  final String lineId;

  @override
  String get loadErrorMessage => 'Hat bilgisi yüklenemedi.';

  @override
  Future<BusLine> fetch() async =>
      await _transportRepository.fetchLine(lineId) ??
      (throw Exception('Hat bulunamadı: $lineId'));
}
