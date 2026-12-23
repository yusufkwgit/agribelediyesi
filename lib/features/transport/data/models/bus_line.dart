import 'bus_timetable.dart';

/// Hat üzerindeki durak.
class BusStop {
  const BusStop({required this.id, required this.name});

  factory BusStop.fromJson(Map<String, dynamic> json) => BusStop(
        id: json['id']! as String,
        name: json['name']! as String,
      );

  final String id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

/// Şehir içi otobüs hattı.
class BusLine {
  const BusLine({
    required this.id,
    required this.code,
    required this.name,
    required this.durationMinutes,
    required this.stops,
    required this.timetable,
  });

  factory BusLine.fromJson(Map<String, dynamic> json) => BusLine(
        id: json['id']! as String,
        code: json['code']! as String,
        name: json['name']! as String,
        durationMinutes: json['durationMinutes']! as int,
        stops: [
          for (final Object? item in json['stops']! as List<dynamic>)
            BusStop.fromJson(item! as Map<String, dynamic>),
        ],
        timetable: BusTimetable.fromJson(
          json['timetable']! as Map<String, dynamic>,
        ),
      );

  final String id;

  /// Araç üzerinde yazan hat kodu, örnek: `A1`
  final String code;

  /// Örnek: `Merkez - Otogar`
  final String name;

  /// Tek yön yaklaşık yolculuk süresi.
  final int durationMinutes;

  /// Kalkıştan varışa doğru sıralı duraklar.
  final List<BusStop> stops;
  final BusTimetable timetable;

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'durationMinutes': durationMinutes,
        'stops': [for (final BusStop stop in stops) stop.toJson()],
        'timetable': timetable.toJson(),
      };
}
