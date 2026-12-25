import 'package:agri_ortak/agri_ortak.dart';

import '../../../../shared/providers/loadable_provider.dart';
import '../../data/repositories/application_guide_repository.dart';

/// Rehber listesinin durumu.
class ApplicationGuidesProvider
    extends LoadableProvider<List<ApplicationGuide>> {
  ApplicationGuidesProvider({required ApplicationGuideRepository repository})
      : _repository = repository;

  final ApplicationGuideRepository _repository;

  @override
  String get loadErrorMessage => 'Başvuru rehberi yüklenemedi.';

  @override
  Future<List<ApplicationGuide>> fetch() => _repository.fetchAll();
}

/// Tek bir rehberin durumu.
class ApplicationGuideProvider extends LoadableProvider<ApplicationGuide> {
  ApplicationGuideProvider({
    required ApplicationGuideRepository repository,
    required this.guideId,
  }) : _repository = repository;

  final ApplicationGuideRepository _repository;
  final String guideId;
  bool _isMissing = false;

  @override
  String get loadErrorMessage =>
      _isMissing ? 'Bu rehber artık yayında değil.' : 'Rehber yüklenemedi.';

  @override
  Future<ApplicationGuide> fetch() async {
    _isMissing = false;
    final ApplicationGuide? guide = await _repository.findById(guideId);
    _isMissing = guide == null;
    return guide ?? (throw Exception('Rehber bulunamadı: $guideId'));
  }
}
