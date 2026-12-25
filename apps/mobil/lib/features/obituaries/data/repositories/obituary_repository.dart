import 'package:agri_ortak/agri_ortak.dart';

/// Vefat ilanı veri kaynağı.
abstract interface class ObituaryRepository {
  /// Gösterim süresi dolmamış ilanlar; cenaze günü en yeni olan önce gelir.
  Future<List<Obituary>> fetchCurrent();
}

/// Vefat ilanlarını belediye API'sinden okur.
class ApiObituaryRepository implements ObituaryRepository {
  const ApiObituaryRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<Obituary>> fetchCurrent() async {
    final Object? json = await _api.send('GET', '/api/obituaries');
    return [
      for (final Object? item in json! as List<dynamic>)
        Obituary.fromJson(item! as Map<String, dynamic>),
    ];
  }
}

/// Testlerde kullanılan, bugüne ait uydurma kayıtlar.
class MockObituaryRepository implements ObituaryRepository {
  const MockObituaryRepository();

  @override
  Future<List<Obituary>> fetchCurrent() async {
    final DateTime today = TurkeyTime.now();
    return [
      Obituary(
        fullName: 'Hacı Ahmet Kaya',
        age: 78,
        neighborhood: 'Fırat Mahallesi',
        funeralDate: today,
        status: FuneralStatus.noonPrayer,
        mosque: 'Merkez Camii',
        cemetery: 'Şehir Mezarlığı',
        condolenceAddress: 'Fırat Mah. Taziye Evi',
      ),
      Obituary(
        fullName: 'Fatma Demir',
        age: 71,
        neighborhood: 'Kazım Karabekir Mahallesi',
        funeralDate: today,
        status: FuneralStatus.afternoonPrayer,
        mosque: 'Ulu Camii',
        cemetery: 'Karasu Mezarlığı',
        condolenceAddress: 'Kazım Karabekir Mah. Kültür Evi',
      ),
      Obituary(
        fullName: 'Mehmet Sıddık Yıldız',
        age: 84,
        neighborhood: 'Fatih Mahallesi',
        funeralDate: today,
        status: FuneralStatus.buried,
        mosque: 'Fatih Camii',
        cemetery: 'Şehir Mezarlığı',
        condolenceAddress: 'Fatih Mah. 412. Sokak',
      ),
    ];
  }
}
