import 'package:flutter/painting.dart';

/// Haber kategorileri; filtre çubuğunda bu sırayla gösterilir. Adları
/// API'deki değerlerle aynıdır.
enum NewsCategory {
  infrastructure('Altyapı'),
  parks('Park & Çevre'),
  social('Sosyal');

  const NewsCategory(this.label);

  final String label;
}

/// Yayındaki belediye haberi.
class NewsArticle {
  const NewsArticle({
    required this.id,
    required this.title,
    required this.category,
    required this.publishedAt,
    this.summary,
    this.content = '',
    this.image,
  });

  /// API görsel adresini sunucuya göre verir; [baseUrl] ile tamamlanır.
  factory NewsArticle.fromJson(
    Map<String, dynamic> json, {
    required Uri baseUrl,
  }) {
    final String? imageUrl = json['imageUrl'] as String?;
    return NewsArticle(
      id: json['id'] as String,
      title: json['title'] as String,
      summary: json['summary'] as String,
      content: json['content'] as String? ?? '',
      category: NewsCategory.values.byName(json['category'] as String),
      publishedAt: DateTime.parse(json['publishedAt'] as String).toLocal(),
      image: imageUrl == null
          ? null
          : NetworkImage(baseUrl.resolve(imageUrl).toString()),
    );
  }

  final String id;
  final String title;
  final NewsCategory category;
  final DateTime publishedAt;
  final String? summary;

  /// Tam metin; liste yanıtlarında gelmez, boş olabilir.
  final String content;

  /// Görseli olmayan haberler yalnızca metinle gösterilir.
  final ImageProvider? image;
}
