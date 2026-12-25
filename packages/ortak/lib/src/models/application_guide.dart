/// Rehberin açılır başlığı, örneğin "Gerekli belgeler".
class GuideSection {
  const GuideSection({required this.title, required this.body});

  factory GuideSection.fromJson(Map<String, dynamic> json) => GuideSection(
        title: json['title'] as String,
        body: json['body'] as String,
      );

  final String title;

  /// Düz metin; `- ` ile başlayan satırlar maddedir.
  final String body;

  /// Boş olmayan satırlar, madde işaretinden arındırılmış olarak.
  List<({String text, bool isBullet})> get lines => [
        for (final String line in body.split('\n').map((line) => line.trim()))
          if (_bullet.firstMatch(line) case final RegExpMatch match)
            (text: line.substring(match.end), isBullet: true)
          else if (line.isNotEmpty)
            (text: line, isBullet: false),
      ];

  /// Başka yerden yapıştırılan metinlerdeki madde işaretleri de tanınır.
  static final RegExp _bullet = RegExp(r'^[-–•*]\s+(?=\S)');

  Map<String, dynamic> toJson() => {'title': title, 'body': body};
}

/// Bir belediye işlemine nasıl başvurulacağını anlatan rehber.
class ApplicationGuide {
  const ApplicationGuide({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.sections,
    this.summary,
    this.phone,
    this.onlineUrl,
  });

  factory ApplicationGuide.fromJson(Map<String, dynamic> json) {
    final String? onlineUrl = json['onlineUrl'] as String?;
    return ApplicationGuide(
      id: json['id'] as String,
      title: json['title'] as String,
      summary: json['summary'] as String?,
      phone: json['phone'] as String?,
      onlineUrl: onlineUrl == null ? null : Uri.tryParse(onlineUrl),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
      sections: [
        for (final Object? section in json['sections'] as List<dynamic>)
          GuideSection.fromJson(section! as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final String title;
  final String? summary;

  /// İşlemi yapan birimin telefonu; girilmemişse `null`.
  final String? phone;

  /// İşlemin internetten yapıldığı resmi sayfa; yoksa `null`.
  final Uri? onlineUrl;

  final DateTime updatedAt;
  final List<GuideSection> sections;
}
