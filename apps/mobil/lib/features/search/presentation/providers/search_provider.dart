import 'package:flutter/foundation.dart';

import '../../data/models/search_result.dart';
import '../../data/repositories/search_repository.dart';

/// Arama ekranının durumu. Yazdıkça arar; geç gelen eski sonuçlar yok sayılır.
class SearchProvider extends ChangeNotifier {
  SearchProvider({required SearchRepository searchRepository})
      : _searchRepository = searchRepository;

  final SearchRepository _searchRepository;

  String _query = '';
  List<SearchResult> _results = const [];
  bool _isLoading = false;
  String? _errorMessage;
  int _requestId = 0;
  bool _disposed = false;

  String get query => _query;
  List<SearchResult> get results => _results;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Sonuçlar bölümlerine göre, [SearchCategory] sırasıyla.
  Map<SearchCategory, List<SearchResult>> get grouped {
    final Map<SearchCategory, List<SearchResult>> groups = {};
    for (final SearchResult result in _results) {
      (groups[result.category] ??= []).add(result);
    }
    return groups;
  }

  Future<void> search(String query) async {
    final String trimmed = query.trim();
    final int requestId = ++_requestId;
    _query = trimmed;
    _errorMessage = null;

    if (trimmed.isEmpty) {
      _results = const [];
      _isLoading = false;
      _notify();
      return;
    }

    _isLoading = true;
    _notify();
    try {
      final List<SearchResult> results =
          await _searchRepository.search(trimmed);
      if (requestId != _requestId) return;
      _results = results;
    } on Object {
      if (requestId != _requestId) return;
      _results = const [];
      _errorMessage = 'Arama yapılamadı.';
    }
    _isLoading = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
