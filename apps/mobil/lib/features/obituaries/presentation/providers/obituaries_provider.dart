import 'package:agri_ortak/agri_ortak.dart';

import '../../../../shared/providers/loadable_provider.dart';
import '../../data/repositories/obituary_repository.dart';

/// Vefat İlanları ekranının durumu: güncel ilanlar ve isim/mahalle araması.
class ObituariesProvider extends LoadableProvider<List<Obituary>> {
  ObituariesProvider({required ObituaryRepository obituaryRepository})
      : _obituaryRepository = obituaryRepository;

  final ObituaryRepository _obituaryRepository;
  String _query = '';

  bool get isSearching => _query.isNotEmpty;

  List<Obituary> get visibleObituaries => [
        for (final Obituary item in data ?? const <Obituary>[])
          if (SearchText.normalize('${item.fullName} ${item.neighborhood}')
              .contains(_query))
            item,
      ];

  /// Görünen ilanlar, cenaze gününe göre gruplu; günler sunucunun sırasındadır.
  List<List<Obituary>> get visibleDays {
    final Map<String, List<Obituary>> days = {};
    for (final Obituary item in visibleObituaries) {
      (days[DateFormatter.isoDate(item.funeralDate)] ??= []).add(item);
    }
    return days.values.toList();
  }

  void search(String query) {
    final String normalized = SearchText.normalize(query);
    if (normalized == _query) return;
    _query = normalized;
    notifyListeners();
  }

  @override
  String get loadErrorMessage => 'Vefat ilanları yüklenemedi.';

  @override
  Future<List<Obituary>> fetch() => _obituaryRepository.fetchCurrent();
}
