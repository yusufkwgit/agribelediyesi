import '../models/obituary.dart';

/// Vefat ilanı verisine erişim sözleşmesi.
abstract interface class ObituaryRepository {
  /// Bugünün ilanlarını döndürür.
  Future<DailyObituaries> fetchToday();
}

/// Tasarımdaki örnek içerikleri döndüren sahte veri kaynağı.
class MockObituaryRepository implements ObituaryRepository {
  const MockObituaryRepository();

  @override
  Future<DailyObituaries> fetchToday() async => DailyObituaries(
        date: DateTime(2026, 12, 17),
        items: const [
          Obituary(
            fullName: 'Hacı Ahmet Kaya',
            age: 78,
            neighborhood: 'Fırat Mahallesi',
            status: FuneralStatus.noonPrayer,
            mosque: 'Merkez Camii',
            cemetery: 'Şehir Mezarlığı',
            condolenceAddress: 'Fırat Mah. Taziye Evi',
          ),
          Obituary(
            fullName: 'Fatma Demir',
            age: 71,
            neighborhood: 'Kazım Karabekir Mahallesi',
            status: FuneralStatus.afternoonPrayer,
            mosque: 'Ulu Camii',
            cemetery: 'Karasu Mezarlığı',
            condolenceAddress: 'Kazım Karabekir Mah. Kültür Evi',
          ),
          Obituary(
            fullName: 'Mehmet Sıddık Yıldız',
            age: 84,
            neighborhood: 'Fatih Mahallesi',
            status: FuneralStatus.buried,
            mosque: 'Fatih Camii',
            cemetery: 'Şehir Mezarlığı',
            condolenceAddress: 'Fatih Mah. 412. Sokak',
          ),
        ],
      );
}
