import '../utils/turkey_time.dart';

/// Mahallenin kar ve yol durumu. Adlar API'dekilerle aynıdır.
enum RoadState {
  closed('Yol kapalı'),
  working('Ekip çalışıyor'),
  open('Yol açık');

  const RoadState(this.label);

  final String label;

  /// Uygulamanın tanımadığı yeni bir değer için `null`.
  static RoadState? tryParse(String? name) => values.asNameMap()[name];
}

/// Tarihler Türkiye saatidir.
class RoadStatus {
  const RoadStatus({
    required this.neighborhood,
    required this.state,
    required this.updatedAt,
    required this.validUntil,
    this.note,
  });

  factory RoadStatus.fromJson(Map<String, dynamic> json) => RoadStatus(
        neighborhood: json['neighborhood'] as String,
        state: RoadState.tryParse(json['state'] as String?),
        note: json['note'] as String?,
        updatedAt: TurkeyTime.parse(json['updatedAt'] as String),
        validUntil: TurkeyTime.parse(json['validUntil'] as String),
      );

  final String neighborhood;
  final RoadState? state;
  final String? note;
  final DateTime updatedAt;

  /// Yenilenmezse durum bu anda vatandaştan kalkar.
  final DateTime validUntil;
}

/// Adlar API'dekilerle aynıdır.
enum NoticeKind {
  waterCut('Su kesintisi'),
  winter('Kış uyarısı');

  const NoticeKind(this.label);

  final String label;

  static NoticeKind? tryParse(String? name) => values.asNameMap()[name];
}

/// Su kesintisi veya kış uyarısı. Tarihler Türkiye saatidir.
class NeighborhoodNotice {
  const NeighborhoodNotice({
    required this.id,
    required this.kind,
    required this.message,
    required this.isCityWide,
    required this.neighborhoods,
    required this.startsAt,
    required this.endsAt,
    required this.visibleUntil,
    required this.updatedAt,
  });

  factory NeighborhoodNotice.fromJson(Map<String, dynamic> json) =>
      NeighborhoodNotice(
        id: json['id'] as String,
        kind: NoticeKind.tryParse(json['kind'] as String?),
        message: json['message'] as String,
        isCityWide: json['isCityWide'] as bool,
        neighborhoods: (json['neighborhoods'] as List<dynamic>).cast<String>(),
        startsAt: TurkeyTime.parse(json['startsAt'] as String),
        endsAt: TurkeyTime.parse(json['endsAt'] as String),
        visibleUntil: TurkeyTime.parse(json['visibleUntil'] as String),
        updatedAt: TurkeyTime.parse(json['updatedAt'] as String),
      );

  final String id;
  final NoticeKind? kind;
  final String message;

  /// Bütün şehri kapsıyorsa [neighborhoods] boştur.
  final bool isCityWide;
  final List<String> neighborhoods;
  final DateTime startsAt;

  /// Su kesintisinde tahminidir; kayıt [visibleUntil] anına kadar görünür.
  final DateTime endsAt;
  final DateTime visibleUntil;
  final DateTime updatedAt;

  bool covers(String neighborhood) =>
      isCityWide || neighborhoods.contains(neighborhood);
}
