/// Hattın yönü. Adlar API'dekilerle aynıdır.
enum BusDirection {
  gidis('Gidiş'),
  donus('Dönüş');

  const BusDirection(this.label);

  final String label;
}

/// Sefer saatlerinin ayrıldığı gün türü. Adlar API'dekilerle aynıdır.
enum DayType {
  haftaIci('Hafta İçi'),
  cumartesi('Cumartesi'),
  pazar('Pazar');

  const DayType(this.label);

  factory DayType.of(DateTime date) => switch (date.weekday) {
        DateTime.saturday => cumartesi,
        DateTime.sunday => pazar,
        _ => haftaIci,
      };

  final String label;
}

/// Hattın bir yönündeki durak.
class BusStop {
  const BusStop({
    required this.name,
    required this.direction,
    this.latitude,
    this.longitude,
  });

  factory BusStop.fromJson(Map<String, dynamic> json) => BusStop(
        name: json['name'] as String,
        direction: BusDirection.values.byName(json['direction'] as String),
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
      );

  final String name;
  final BusDirection direction;
  final double? latitude;
  final double? longitude;

  /// Örnek: `39.7191,43.0503`; konumu girilmemişse `null`.
  String? get coordinates =>
      latitude == null || longitude == null ? null : '$latitude,$longitude';

  Map<String, dynamic> toJson() => {
        'name': name,
        'direction': direction.name,
        'latitude': latitude,
        'longitude': longitude,
      };
}

/// Listede ve aramada kullanılan hat özeti.
class BusRouteSummary {
  const BusRouteSummary({
    required this.id,
    required this.code,
    required this.name,
    required this.startPoint,
    required this.endPoint,
    required this.stopNames,
  });

  factory BusRouteSummary.fromJson(Map<String, dynamic> json) =>
      BusRouteSummary(
        id: json['id'] as String,
        code: json['code'] as String,
        name: json['name'] as String,
        startPoint: json['startPoint'] as String,
        endPoint: json['endPoint'] as String,
        stopNames: (json['stopNames'] as List<dynamic>).cast<String>(),
      );

  final String id;

  /// Araç üzerinde yazan hat numarası.
  final String code;
  final String name;
  final String startPoint;
  final String endPoint;

  /// İki yöndeki durakların tekrarsız adları.
  final List<String> stopNames;
}

/// Bir yön ve gün türündeki kalkışlar.
typedef BusScheduleKey = (BusDirection, DayType);

/// Hattın durakları ve ilk duraktan kalkış saatleri.
class BusRoute {
  const BusRoute({
    required this.code,
    required this.name,
    required this.startPoint,
    required this.endPoint,
    required this.description,
    required this.stops,
    required this.schedules,
  });

  factory BusRoute.fromJson(Map<String, dynamic> json) => BusRoute(
        code: json['code'] as String,
        name: json['name'] as String,
        startPoint: json['startPoint'] as String,
        endPoint: json['endPoint'] as String,
        description: json['description'] as String?,
        stops: [
          for (final Object? item in json['stops'] as List<dynamic>)
            BusStop.fromJson(item! as Map<String, dynamic>),
        ],
        schedules: {
          for (final Object? item in json['schedules'] as List<dynamic>)
            if (item case final Map<String, dynamic> schedule)
              (
                BusDirection.values.byName(schedule['direction'] as String),
                DayType.values.byName(schedule['dayType'] as String),
              ): [
                // API saniyeyi de yazar: `06:30:00`
                for (final Object? time
                    in schedule['departures'] as List<dynamic>)
                  (time! as String).substring(0, 5),
              ],
        },
      );

  final String code;
  final String name;
  final String startPoint;
  final String endPoint;
  final String? description;

  /// Her yönün durakları kendi içinde sıralıdır.
  final List<BusStop> stops;

  /// Kalkış saatleri (`HH:mm`), sıralı.
  final Map<BusScheduleKey, List<String>> schedules;

  List<BusStop> stopsOf(BusDirection direction) => [
        for (final BusStop stop in stops)
          if (stop.direction == direction) stop,
      ];

  List<String> departures(BusDirection direction, DayType day) =>
      schedules[(direction, day)] ?? const [];

  /// Durağı veya seferi girilmiş yönler.
  List<BusDirection> get directions => [
        for (final BusDirection direction in BusDirection.values)
          if (stops.any((stop) => stop.direction == direction) ||
              schedules.entries.any(
                (entry) => entry.key.$1 == direction && entry.value.isNotEmpty,
              ))
            direction,
      ];

  /// Örnek: `Kent Meydanı → Otogar`
  String directionTitle(BusDirection direction) => switch (direction) {
        BusDirection.gidis => '$startPoint → $endPoint',
        BusDirection.donus => '$endPoint → $startPoint',
      };

  /// API'nin hat bilgisi alanları; duraklar ve saatler dahildir.
  Map<String, dynamic> toJson() => {
        'code': code,
        'name': name,
        'startPoint': startPoint,
        'endPoint': endPoint,
        'description': description,
        'stops': [for (final BusStop stop in stops) stop.toJson()],
        'schedules': [
          for (final MapEntry(key: (direction, day), value: times)
              in schedules.entries)
            if (times.isNotEmpty)
              {
                'direction': direction.name,
                'dayType': day.name,
                'departures': [for (final String time in times) '$time:00'],
              },
        ],
      };
}
