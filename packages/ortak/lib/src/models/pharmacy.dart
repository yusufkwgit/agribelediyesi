import '../utils/date_formatter.dart';
import '../utils/turkey_time.dart';

/// Ağrı'nın ilçeleri; nöbetçi eczane filtresinde bu sırayla gösterilir.
/// Adlar API'dekilerle aynıdır.
enum District {
  merkez('Merkez'),
  diyadin('Diyadin'),
  dogubayazit('Doğubayazıt'),
  eleskirt('Eleşkirt'),
  hamur('Hamur'),
  patnos('Patnos'),
  taslicay('Taşlıçay'),
  tutak('Tutak');

  const District(this.label);

  final String label;
}

class Pharmacy {
  const Pharmacy({
    required this.name,
    required this.phone,
    required this.address,
    required this.district,
  });

  factory Pharmacy.fromJson(Map<String, dynamic> json) => Pharmacy(
        name: json['name'] as String,
        phone: json['phone'] as String,
        address: json['address'] as String,
        district: District.values.byName(json['district'] as String),
      );

  final String name;
  final String phone;
  final String address;
  final District district;
}

/// Şu an geçerli nöbet listesi. Nöbet girilmemişse saatler `null`, liste boştur.
class DutyRoster {
  const DutyRoster({
    required this.date,
    required this.startsAt,
    required this.endsAt,
    required this.pharmacies,
  });

  factory DutyRoster.fromJson(Map<String, dynamic> json) {
    final String? startsAt = json['startsAt'] as String?;
    final String? endsAt = json['endsAt'] as String?;
    return DutyRoster(
      date: DateTime.parse(json['date'] as String),
      startsAt: startsAt == null ? null : TurkeyTime.parse(startsAt),
      endsAt: endsAt == null ? null : TurkeyTime.parse(endsAt),
      pharmacies: [
        for (final Object? item in json['pharmacies'] as List<dynamic>)
          Pharmacy.fromJson(item! as Map<String, dynamic>),
      ],
    );
  }

  /// Nöbetin başladığı gün.
  final DateTime date;

  /// Türkiye saatiyle başlangıç.
  final DateTime? startsAt;

  /// Türkiye saatiyle bitiş; ertesi sabahtır.
  final DateTime? endsAt;
  final List<Pharmacy> pharmacies;

  /// Örnek: `18:00 – 08:00`
  String? get hours => switch ((startsAt, endsAt)) {
        (final DateTime start, final DateTime end) =>
          '${DateFormatter.time(start)} – ${DateFormatter.time(end)}',
        _ => null,
      };

  /// [now] Türkiye saatidir ([TurkeyTime.now]).
  bool isOnDutyAt(DateTime now) => switch ((startsAt, endsAt)) {
        (final DateTime start, final DateTime end) =>
          !now.isBefore(start) && now.isBefore(end),
        _ => false,
      };
}
