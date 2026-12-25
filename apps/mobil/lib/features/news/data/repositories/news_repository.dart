import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/painting.dart';

import '../../../../core/constants/app_constants.dart';

/// Haber verisine erişim sözleşmesi.
abstract interface class NewsRepository {
  /// Haberleri yeniden eskiye sıralı döndürür.
  Future<List<NewsArticle>> fetchAll();

  Future<NewsArticle?> findById(String id);
}

/// Haberleri belediye API'sinden okur.
class ApiNewsRepository implements NewsRepository {
  const ApiNewsRepository(this._api);

  static const String _path = '/api/news';

  final ApiClient _api;

  @override
  Future<List<NewsArticle>> fetchAll() async {
    final Object? json = await _api.send('GET', _path);
    return [for (final Object? item in json! as List<dynamic>) _parse(item)];
  }

  @override
  Future<NewsArticle?> findById(String id) async {
    try {
      return _parse(await _api.send('GET', '$_path/$id'));
    } on ApiException catch (error) {
      if (error.isNotFound) return null;
      rethrow;
    }
  }

  NewsArticle _parse(Object? json) => NewsArticle.fromJson(
        json! as Map<String, dynamic>,
        baseUrl: _api.baseUrl,
      );
}

/// Testlerde kullanılan örnek haberler.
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
      image: const AssetImage(AppAssets.newsPark),
    ),
    NewsArticle(
      id: '2',
      title: "Fırat Mahallesi 927. Sokak'ta 200 Metrelik Hat Yenilendi",
      category: NewsCategory.infrastructure,
      publishedAt: DateTime(2026, 12, 15),
      image: const AssetImage(AppAssets.newsWaterLine),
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
