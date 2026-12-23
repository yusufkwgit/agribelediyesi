import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/announcement_filter.dart';
import '../../data/repositories/announcement_repository.dart';

/// Duyurular ekranının durumu: liste, kategori filtresi ve arama.
class AnnouncementsProvider extends ChangeNotifier {
  AnnouncementsProvider({
    required AnnouncementRepository announcementRepository,
  }) : _announcementRepository = announcementRepository;

  final AnnouncementRepository _announcementRepository;

  List<Announcement> _announcements = const [];
  AnnouncementFilter? _selectedFilter;
  String _query = '';
  bool _isLoading = false;
  String? _errorMessage;
  bool _isDisposed = false;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// `null` ise "Tümü" seçilidir.
  AnnouncementFilter? get selectedFilter => _selectedFilter;

  bool get isFiltering => _selectedFilter != null || _query.isNotEmpty;

  /// Kategori ve arama filtresinden geçen duyurular.
  List<Announcement> get visibleAnnouncements => _announcements
      .where(
        (item) =>
            (_selectedFilter?.categories.contains(item.category) ?? true) &&
            SearchText.normalize('${item.title} ${item.summary}')
                .contains(_query),
      )
      .toList(growable: false);

  void selectFilter(AnnouncementFilter? filter) {
    if (filter == _selectedFilter) return;
    _selectedFilter = filter;
    notifyListeners();
  }

  void search(String query) {
    final String normalized = SearchText.normalize(query);
    if (normalized == _query) return;
    _query = normalized;
    notifyListeners();
  }

  Future<void> loadAnnouncements() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _announcements = await _announcementRepository.fetchAll();
    } on Exception {
      _errorMessage = 'Duyurular yüklenemedi.';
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
