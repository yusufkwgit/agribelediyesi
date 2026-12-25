import 'package:agri_ortak/agri_ortak.dart';

import '../../../../shared/providers/loadable_provider.dart';
import '../../data/repositories/tender_repository.dart';

/// İhale İlanları ekranının durumu.
class TendersProvider extends LoadableProvider<List<Tender>> {
  TendersProvider({required TenderRepository tenderRepository})
      : _tenderRepository = tenderRepository;

  final TenderRepository _tenderRepository;

  @override
  String get loadErrorMessage => 'İhale ilanları yüklenemedi.';

  @override
  Future<List<Tender>> fetch() => _tenderRepository.fetchAll();
}
