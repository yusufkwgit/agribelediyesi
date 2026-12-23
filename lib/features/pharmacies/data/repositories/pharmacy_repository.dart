import '../models/pharmacy.dart';

/// Nöbetçi eczane verisine erişim sözleşmesi.
abstract interface class PharmacyRepository {
  Future<DutyRoster> fetchRoster();
}

/// Tasarımdaki örnek içerikleri döndüren sahte veri kaynağı. Tasarımda
/// yalnızca Merkez ilçesi için kayıt vardır.
class MockPharmacyRepository implements PharmacyRepository {
  const MockPharmacyRepository();

  @override
  Future<DutyRoster> fetchRoster() async => DutyRoster(
        date: DateTime(2026, 12, 17),
        hours: '18:00 – 08:00',
        pharmacies: const [
          Pharmacy(
            name: 'Şifa Eczanesi',
            phone: '0472 215 34 12',
            address: 'Cumhuriyet Caddesi No:42, Devlet Hastanesi Karşısı, '
                'Merkez / Ağrı',
            district: District.merkez,
            isOpen: true,
          ),
          Pharmacy(
            name: 'Aras Eczanesi',
            phone: '0472 216 48 90',
            address: 'Kağızman Caddesi No:18, Kent Meydanı Yanı, '
                'Merkez / Ağrı',
            district: District.merkez,
            isOpen: true,
          ),
        ],
      );
}
