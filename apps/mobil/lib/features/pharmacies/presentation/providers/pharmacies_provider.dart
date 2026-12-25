import 'package:agri_ortak/agri_ortak.dart';

import '../../../../shared/providers/loadable_provider.dart';
import '../../data/repositories/pharmacy_repository.dart';

/// Nöbetçi Eczaneler ekranının durumu: nöbet listesi ve seçili ilçe.
class PharmaciesProvider extends LoadableProvider<DutyRoster> {
  PharmaciesProvider({required PharmacyRepository pharmacyRepository})
      : _pharmacyRepository = pharmacyRepository;

  final PharmacyRepository _pharmacyRepository;
  District _district = District.merkez;

  District get district => _district;

  /// Seçili ilçedeki nöbetçi eczaneler.
  List<Pharmacy> get visiblePharmacies => [
        for (final Pharmacy item in data?.pharmacies ?? const <Pharmacy>[])
          if (item.district == _district) item,
      ];

  void selectDistrict(District district) {
    if (district == _district) return;
    _district = district;
    notifyListeners();
  }

  @override
  String get loadErrorMessage => 'Nöbetçi eczaneler yüklenemedi.';

  @override
  Future<DutyRoster> fetch() => _pharmacyRepository.fetchRoster();
}
