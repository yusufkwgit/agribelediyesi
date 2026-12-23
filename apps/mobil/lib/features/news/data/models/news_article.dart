/// Haber kategorileri; filtre çubuğunda bu sırayla gösterilir.
enum NewsCategory {
  infrastructure('Altyapı'),
  parks('Park & Çevre'),
  social('Sosyal');

  const NewsCategory(this.label);

  final String label;
}

/// Belediye haberi.
class NewsArticle {
  const NewsArticle({
    required this.id,
    required this.title,
    required this.category,
    required this.publishedAt,
    this.summary,
    this.imageAsset,
  });

  final String id;
  final String title;
  final NewsCategory category;
  final DateTime publishedAt;
  final String? summary;

  /// Görseli olmayan haberler yalnızca metinle gösterilir.
  final String? imageAsset;
}
