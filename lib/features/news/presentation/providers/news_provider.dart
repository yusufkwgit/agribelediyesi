import 'package:flutter/foundation.dart';

import '../../../../shared/utils/search_text.dart';
import '../../data/models/news_article.dart';
import '../../data/repositories/news_repository.dart';

/// Haberler ekranının durumu: liste, kategori filtresi ve arama.
class NewsProvider extends ChangeNotifier {
  NewsProvider({required NewsRepository newsRepository})
      : _newsRepository = newsRepository;

  final NewsRepository _newsRepository;

  List<NewsArticle> _articles = const [];
  NewsCategory? _selectedCategory;
  String _query = '';
  bool _isLoading = false;
  String? _errorMessage;
  bool _isDisposed = false;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// `null` ise "Tümü" seçilidir.
  NewsCategory? get selectedCategory => _selectedCategory;

  bool get isFiltering => _selectedCategory != null || _query.isNotEmpty;

  /// Kategori ve arama filtresinden geçen haberler.
  List<NewsArticle> get visibleArticles => _articles
      .where(
        (article) =>
            (_selectedCategory == null ||
                article.category == _selectedCategory) &&
            SearchText.normalize('${article.title} ${article.summary ?? ''}')
                .contains(_query),
      )
      .toList(growable: false);

  void selectCategory(NewsCategory? category) {
    if (category == _selectedCategory) return;
    _selectedCategory = category;
    notifyListeners();
  }

  void search(String query) {
    final String normalized = SearchText.normalize(query);
    if (normalized == _query) return;
    _query = normalized;
    notifyListeners();
  }

  Future<void> loadNews() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _articles = await _newsRepository.fetchAll();
    } on Exception {
      _errorMessage = 'Haberler yüklenemedi.';
    } finally {
      _isLoading = false;
      // Yükleme sürerken sayfadan çıkılmış olabilir.
      if (!_isDisposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
