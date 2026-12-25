/// Cenazenin hangi vakitte kaldırılacağı veya defnin tamamlandığı bilgisi.
/// Adlar API'dekilerle aynıdır.
enum FuneralStatus {
  morningPrayer('Sabah Namazı'),
  noonPrayer('Öğle Namazı'),
  fridayPrayer('Cuma Namazı'),
  afternoonPrayer('İkindi Namazı'),
  buried('Defin Tamamlandı');

  const FuneralStatus(this.label);

  final String label;

  /// Uygulamanın tanımadığı yeni bir değer için `null`.
  static FuneralStatus? tryParse(String? name) => values.asNameMap()[name];
}

/// Vefat ilanı.
class Obituary {
  const Obituary({
    required this.fullName,
    required this.neighborhood,
    required this.funeralDate,
    required this.status,
    required this.mosque,
    required this.cemetery,
    this.age,
    this.condolenceAddress,
  });

  factory Obituary.fromJson(Map<String, dynamic> json) => Obituary(
        fullName: json['fullName'] as String,
        age: json['age'] as int?,
        neighborhood: json['neighborhood'] as String,
        funeralDate: DateTime.parse(json['funeralDate'] as String),
        status: FuneralStatus.tryParse(json['status'] as String?),
        mosque: json['mosque'] as String,
        cemetery: json['cemetery'] as String,
        condolenceAddress: json['condolenceAddress'] as String?,
      );

  final String fullName;

  /// Bilinmiyorsa `null`.
  final int? age;
  final String neighborhood;

  /// Cenaze günü; saat taşımaz.
  final DateTime funeralDate;
  final FuneralStatus? status;
  final String mosque;
  final String cemetery;

  /// Aile paylaşmak istemezse `null`.
  final String? condolenceAddress;

  /// Örnek: `Fatma Demir (71)`
  String get nameWithAge => age == null ? fullName : '$fullName ($age)';
}
