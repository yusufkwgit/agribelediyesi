/// Duyuru kategorisi. Adları API'deki değerlerle aynıdır.
enum AnnouncementCategory {
  infrastructure('Altyapı'),
  tax('Vergi'),
  zoning('İmar'),
  tender('İhale');

  const AnnouncementCategory(this.label);

  final String label;
}

/// Yayındaki belediye duyurusu.
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.summary,
    required this.category,
    required this.publishedAt,
    this.content = '',
  });

  factory Announcement.fromJson(Map<String, dynamic> json) => Announcement(
        id: json['id'] as String,
        title: json['title'] as String,
        summary: json['summary'] as String,
        content: json['content'] as String? ?? '',
        category: AnnouncementCategory.values.byName(
          json['category'] as String,
        ),
        publishedAt: DateTime.parse(json['publishedAt'] as String).toLocal(),
      );

  final String id;
  final String title;
  final String summary;
  final AnnouncementCategory category;
  final DateTime publishedAt;

  /// Tam metin; liste yanıtlarında gelmez, boş olabilir.
  final String content;
}
