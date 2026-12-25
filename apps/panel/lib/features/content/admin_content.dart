import 'package:agri_ortak/agri_ortak.dart';

/// Etkinliğin zamanı (Türkiye saatiyle) ve yeri.
typedef EventSchedule = ({DateTime startsAt, DateTime? endsAt, String venue});

/// İhale tarihi (Türkiye saatiyle), numarası ve resmi ilan sayfası.
typedef TenderInfo = ({DateTime? tenderAt, String number, String officialUrl});

/// Paneldeki duyuru, haber, etkinlik veya ihale; taslak da olabilir.
class AdminContent {
  const AdminContent({
    required this.id,
    required this.title,
    required this.summary,
    required this.content,
    required this.category,
    required this.imageUrl,
    required this.isPublished,
    required this.publishedAt,
    required this.updatedAt,
    required this.schedule,
    required this.isPast,
    required this.tender,
  });

  factory AdminContent.fromJson(Map<String, dynamic> json) {
    final String? publishedAt = json['publishedAt'] as String?;
    return AdminContent(
      id: json['id'] as String,
      title: json['title'] as String,
      summary: json['summary'] as String? ?? '',
      content: json['content'] as String? ?? '',
      category: json['category'] as String?,
      imageUrl: json['imageUrl'] as String?,
      isPublished: json['isPublished'] as bool,
      publishedAt:
          publishedAt == null ? null : DateTime.parse(publishedAt).toLocal(),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
      schedule: _schedule(json),
      isPast: json['isPast'] as bool? ?? false,
      tender: _tender(json),
    );
  }

  static EventSchedule? _schedule(Map<String, dynamic> json) {
    final String? startsAt = json['startsAt'] as String?;
    if (startsAt == null) return null;
    final String? endsAt = json['endsAt'] as String?;
    return (
      startsAt: TurkeyTime.parse(startsAt),
      endsAt: endsAt == null ? null : TurkeyTime.parse(endsAt),
      venue: json['venue'] as String,
    );
  }

  static TenderInfo? _tender(Map<String, dynamic> json) {
    final String? officialUrl = json['officialUrl'] as String?;
    if (officialUrl == null) return null;
    final String? tenderAt = json['tenderAt'] as String?;
    return (
      tenderAt: tenderAt == null ? null : TurkeyTime.parse(tenderAt),
      number: json['number'] as String? ?? '',
      officialUrl: officialUrl,
    );
  }

  final String id;
  final String title;

  /// Etkinliklerde boştur.
  final String summary;

  /// Liste yanıtında gelmez.
  final String content;

  /// API'deki kategori adı; ihalelerde `null`.
  final String? category;

  /// Sunucuya göre adres (`/uploads/…`).
  final String? imageUrl;
  final bool isPublished;

  /// Etkinliklerde ve hiç yayımlanmamış kayıtlarda `null`.
  final DateTime? publishedAt;
  final DateTime updatedAt;

  /// Yalnızca etkinliklerde bulunur.
  final EventSchedule? schedule;

  /// Bitmiş etkinlik; vatandaşın listesinde görünmez.
  final bool isPast;

  /// Yalnızca ihalelerde bulunur.
  final TenderInfo? tender;
}

/// Formdan gönderilen alanlar.
typedef ContentDraft = ({
  String title,
  String summary,
  String content,
  String? category,
  String? imageUrl,
  EventSchedule? schedule,
  TenderInfo? tender,
  bool isPublished,
});
