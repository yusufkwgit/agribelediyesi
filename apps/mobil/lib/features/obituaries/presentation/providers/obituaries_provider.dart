import '../../../../shared/providers/loadable_provider.dart';
import '../../../../shared/utils/search_text.dart';
import '../../data/models/obituary.dart';
import '../../data/repositories/obituary_repository.dart';

/// Vefat İlanları ekranının durumu: günün ilanları ve isim/mahalle araması.
class ObituariesProvider extends LoadableProvider<DailyObituaries> {
  ObituariesProvider({required ObituaryRepository obituaryRepository})
      : _obituaryRepository = obituaryRepository;

  final ObituaryRepository _obituaryRepository;
  String _query = '';

  bool get isSearching => _query.isNotEmpty;

  List<Obituary> get visibleObituaries => [
        for (final Obituary item in data?.items ?? const <Obituary>[])
          if (SearchText.normalize('${item.fullName} ${item.neighborhood}')
              .contains(_query))
            item,
      ];

  void search(String query) {
    final String normalized = SearchText.normalize(query);
    if (normalized == _query) return;
    _query = normalized;
    notifyListeners();
  }

  @override
  String get loadErrorMessage => 'Vefat ilanları yüklenemedi.';

  @override
  Future<DailyObituaries> fetch() => _obituaryRepository.fetchToday();
}
