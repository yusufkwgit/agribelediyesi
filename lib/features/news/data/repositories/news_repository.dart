import '../../../../core/constants/app_constants.dart';
import '../models/news_article.dart';

/// Haber verisine erişim sözleşmesi.
abstract interface class NewsRepository {
  /// Haberleri yeniden eskiye sıralı döndürür.
  Future<List<NewsArticle>> fetchAll();

  Future<NewsArticle?> findById(String id);
}

/// Tasarımdaki örnek içerikleri döndüren sahte veri kaynağı.
class MockNewsRepository implements NewsRepository {
  const MockNewsRepository();

  static final List<NewsArticle> _items = [
    NewsArticle(
      id: '1',
      title: "Ağrı Belediyesi'nden Çifte Park Açılışı",
      summary: 'Fatih ve Kazım Karabekir mahallelerinde tamamlanan yeni yeşil '
          'alanlar vatandaşların hizmetine sunuldu.',
      category: NewsCategory.parks,
      publishedAt: DateTime(2026, 12, 17),
      imageAsset: AppAssets.newsPark,
    ),
    NewsArticle(
      id: '2',
      title: "Fırat Mahallesi 927. Sokak'ta 200 Metrelik Hat Yenilendi",
      category: NewsCategory.infrastructure,
      publishedAt: DateTime(2026, 12, 15),
      imageAsset: AppAssets.newsWaterLine,
    ),
    NewsArticle(
      id: '3',
      title: "Kadın Kent Bostanı'nda Sezonun Son Hasadı Yapıldı",
      category: NewsCategory.social,
      publishedAt: DateTime(2026, 12, 12),
    ),
  ];

  @override
  Future<List<NewsArticle>> fetchAll() async => List.unmodifiable(_items);

  @override
  Future<NewsArticle?> findById(String id) async {
    for (final NewsArticle item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }
}
