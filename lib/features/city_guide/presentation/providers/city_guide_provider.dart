import '../../../../shared/providers/loadable_provider.dart';
import '../../../../shared/utils/search_text.dart';
import '../../data/models/city_guide.dart';
import '../../data/models/city_place.dart';
import '../../data/repositories/city_guide_repository.dart';

/// Bilgi ve mahalle sayfalarının durumu: şehir verisi ve mahalle araması.
class CityGuideProvider extends LoadableProvider<CityGuide> {
  CityGuideProvider({required CityGuideRepository cityGuideRepository})
      : _cityGuideRepository = cityGuideRepository;

  final CityGuideRepository _cityGuideRepository;
  String _query = '';

  bool get isSearching => _query.isNotEmpty;

  List<CityPlace> get visiblePlaces => [
        for (final CityPlace place in data?.places ?? const <CityPlace>[])
          if (SearchText.normalize(place.name).contains(_query)) place,
      ];

  void searchPlaces(String query) {
    final String normalized = SearchText.normalize(query);
    if (normalized == _query) return;
    _query = normalized;
    notifyListeners();
  }

  @override
  String get loadErrorMessage => 'Şehir bilgileri yüklenemedi.';

  @override
  Future<CityGuide> fetch() => _cityGuideRepository.fetchGuide();
}
