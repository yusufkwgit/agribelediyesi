import 'package:agri_ortak/agri_ortak.dart';

/// Paneldeki duyuru; taslak da olabilir.
class AdminAnnouncement {
  const AdminAnnouncement({
    required this.id,
    required this.title,
    required this.summary,
    required this.content,
    required this.category,
    required this.isPublished,
    required this.publishedAt,
    required this.updatedAt,
  });

  factory AdminAnnouncement.fromJson(Map<String, dynamic> json) {
    final String? publishedAt = json['publishedAt'] as String?;
    return AdminAnnouncement(
      id: json['id'] as String,
      title: json['title'] as String,
      summary: json['summary'] as String,
      content: json['content'] as String? ?? '',
      category:
          AnnouncementCategory.values.byName(json['category'] as String),
      isPublished: json['isPublished'] as bool,
      publishedAt:
          publishedAt == null ? null : DateTime.parse(publishedAt).toLocal(),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
    );
  }

  final String id;
  final String title;
  final String summary;

  /// Liste yanıtında gelmez.
  final String content;
  final AnnouncementCategory category;
  final bool isPublished;
  final DateTime? publishedAt;
  final DateTime updatedAt;
}

/// Formdan gönderilen alanlar.
typedef AnnouncementDraft = ({
  String title,
  String summary,
  String content,
  AnnouncementCategory category,
  bool isPublished,
});
