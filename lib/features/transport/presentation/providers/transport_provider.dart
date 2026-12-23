import '../../../../shared/providers/loadable_provider.dart';
import '../../../../shared/utils/search_text.dart';
import '../../data/models/bus_line.dart';
import '../../data/models/bus_timetable.dart';
import '../../data/repositories/transport_repository.dart';

/// Hat listesi, hat araması ve sefer saatleri seçimlerinin durumu.
class TransportProvider extends LoadableProvider<List<BusLine>> {
  TransportProvider({required TransportRepository transportRepository})
      : _transportRepository = transportRepository;

  final TransportRepository _transportRepository;
  String _query = '';
  String? _selectedLineId;
  ServiceDay _day = ServiceDay.weekday;

  List<BusLine> get lines => data ?? const [];
  ServiceDay get day => _day;

  /// Hat kodu, hat adı veya durak adı aramayla eşleşen hatlar.
  List<BusLine> get visibleLines {
    final String query = SearchText.normalize(_query);
    if (query.isEmpty) return lines;
    return [
      for (final BusLine line in lines)
        if (_matches(line, query)) line,
    ];
  }

  /// Sefer saatleri gösterilen hat; seçim yapılmadıysa ilk hattır.
  BusLine? get selectedLine {
    for (final BusLine line in lines) {
      if (line.id == _selectedLineId) return line;
    }
    return lines.firstOrNull;
  }

  void search(String query) {
    if (query == _query) return;
    _query = query;
    notifyListeners();
  }

  void selectLine(BusLine line) {
    if (line.id == _selectedLineId) return;
    _selectedLineId = line.id;
    notifyListeners();
  }

  void selectDay(ServiceDay day) {
    if (day == _day) return;
    _day = day;
    notifyListeners();
  }

  static bool _matches(BusLine line, String query) =>
      SearchText.normalize('${line.code} ${line.name}').contains(query) ||
      line.stops.any(
        (stop) => SearchText.normalize(stop.name).contains(query),
      );

  @override
  String get loadErrorMessage => 'Otobüs hatları yüklenemedi.';

  @override
  Future<List<BusLine>> fetch() => _transportRepository.fetchLines();
}
