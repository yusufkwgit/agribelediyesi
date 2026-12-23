/// Cenazenin hangi vakitte kaldırılacağı veya defnin tamamlandığı bilgisi.
enum FuneralStatus {
  noonPrayer('Öğle Namazı'),
  afternoonPrayer('İkindi Namazı'),
  buried('Defin Tamamlandı');

  const FuneralStatus(this.label);

  final String label;
}

/// Vefat ilanı.
class Obituary {
  const Obituary({
    required this.fullName,
    required this.age,
    required this.neighborhood,
    required this.status,
    required this.mosque,
    required this.cemetery,
    required this.condolenceAddress,
  });

  final String fullName;
  final int age;
  final String neighborhood;
  final FuneralStatus status;
  final String mosque;
  final String cemetery;
  final String condolenceAddress;
}

/// Bir güne ait vefat ilanları.
class DailyObituaries {
  const DailyObituaries({required this.date, required this.items});

  final DateTime date;
  final List<Obituary> items;
}
