import 'package:agri_ortak/agri_ortak.dart';

/// Nöbetçi eczane verisine erişim sözleşmesi.
abstract interface class PharmacyRepository {
  /// Şu an geçerli nöbet; gece yarısından sonra önceki günün nöbetidir.
  Future<DutyRoster> fetchRoster();
}

/// Nöbeti belediye API'sinden okur.
class ApiPharmacyRepository implements PharmacyRepository {
  const ApiPharmacyRepository(this._api);

  final ApiClient _api;

  @override
  Future<DutyRoster> fetchRoster() async {
    final Object? json = await _api.send('GET', '/api/pharmacies/on-duty');
    return DutyRoster.fromJson(json! as Map<String, dynamic>);
  }
}

/// Testlerde kullanılan uydurma nöbet; yalnızca Merkez ilçesinde kayıt vardır.
class MockPharmacyRepository implements PharmacyRepository {
  const MockPharmacyRepository();

  @override
  Future<DutyRoster> fetchRoster() async {
    final DateTime now = TurkeyTime.now();
    return DutyRoster(
      date: now,
      startsAt: DateTime.utc(now.year, now.month, now.day, 18),
      endsAt: DateTime.utc(now.year, now.month, now.day + 1, 8),
      pharmacies: const [
        Pharmacy(
          name: 'Şifa Eczanesi',
          phone: '0472 215 34 12',
          address: 'Cumhuriyet Caddesi No:42, Devlet Hastanesi Karşısı, '
              'Merkez / Ağrı',
          district: District.merkez,
        ),
        Pharmacy(
          name: 'Aras Eczanesi',
          phone: '0472 216 48 90',
          address: 'Kağızman Caddesi No:18, Kent Meydanı Yanı, '
              'Merkez / Ağrı',
          district: District.merkez,
        ),
      ],
    );
  }
}
