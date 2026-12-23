import 'package:flutter/foundation.dart';

import '../../../announcements/data/models/announcement.dart';
import '../../../announcements/data/repositories/announcement_repository.dart';
import '../../../news/data/models/news_article.dart';
import '../../../news/data/repositories/news_repository.dart';
import '../../data/home_content.dart';
import '../../data/models/home_shortcut.dart';

/// Ana sayfa ekran durumu.
class HomeProvider extends ChangeNotifier {
  HomeProvider({
    required AnnouncementRepository announcementRepository,
    required NewsRepository newsRepository,
  })  : _announcementRepository = announcementRepository,
        _newsRepository = newsRepository;

  /// Banner'da gösterilecek en fazla haber sayısı.
  static const int maxLatestNews = 4;

  final AnnouncementRepository _announcementRepository;
  final NewsRepository _newsRepository;

  List<Announcement> _announcements = const [];
  List<NewsArticle> _latestNews = const [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Announcement> get announcements => _announcements;

  /// Banner'daki en güncel haberler, yeniden eskiye.
  List<NewsArticle> get latestNews => _latestNews;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<HomeShortcut> get eServices => HomeContent.eServices;

  /// Bildirim sistemi bu aşamada yok; tasarımdaki rozet için örnek değer.
  int get unreadNotificationCount => 3;

  Future<void> load() => Future.wait([loadAnnouncements(), loadLatestNews()]);

  Future<void> loadLatestNews() async {
    try {
      final List<NewsArticle> articles = await _newsRepository.fetchAll();
      _latestNews = articles.take(maxLatestNews).toList(growable: false);
      notifyListeners();
    } on Exception {
      // Haber alınamazsa banner eldeki slaytlarla devam eder.
    }
  }

  Future<void> loadAnnouncements() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _announcements = await _announcementRepository.fetchLatest();
    } on Exception {
      _errorMessage = 'Duyurular yüklenemedi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
