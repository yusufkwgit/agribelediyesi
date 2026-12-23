import 'city_image.dart';

/// "Ağrı'yı Tanıyın" altındaki bilgi konusu (Tarihçe, Turizm vb.).
class CityTopic {
  const CityTopic({
    required this.id,
    required this.title,
    required this.sections,
  });

  factory CityTopic.fromJson(Map<String, dynamic> json) => CityTopic(
        id: json['id'] as String,
        title: json['title'] as String,
        sections: [
          for (final Object? item in json['sections'] as List<dynamic>)
            CitySection.fromJson(item! as Map<String, dynamic>),
        ],
      );

  final String id;
  final String title;
  final List<CitySection> sections;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'sections': [
          for (final CitySection section in sections) section.toJson(),
        ],
      };
}

/// Alt başlık ve altındaki kısa paragraflar, maddeler ve görseller.
class CitySection {
  const CitySection({
    required this.heading,
    this.group,
    this.paragraphs = const [],
    this.items = const [],
    this.images = const [],
  });

  factory CitySection.fromJson(Map<String, dynamic> json) => CitySection(
        heading: json['heading'] as String,
        group: json['group'] as String?,
        paragraphs: _strings(json['paragraphs']),
        items: _strings(json['items']),
        images: [
          for (final Object? item
              in json['images'] as List<dynamic>? ?? const [])
            CityImage.fromJson(item! as Map<String, dynamic>),
        ],
      );

  final String heading;

  /// Bu bölümle başlayan üst başlık (ör. "Termal Turizmi").
  final String? group;
  final List<String> paragraphs;
  final List<String> items;
  final List<CityImage> images;

  Map<String, dynamic> toJson() => {
        if (group != null) 'group': group,
        'heading': heading,
        if (paragraphs.isNotEmpty) 'paragraphs': paragraphs,
        if (items.isNotEmpty) 'items': items,
        if (images.isNotEmpty)
          'images': [for (final CityImage image in images) image.toJson()],
      };

  static List<String> _strings(Object? value) =>
      List<String>.unmodifiable(value as List<dynamic>? ?? const []);
}
