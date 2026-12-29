import 'package:agri_ortak/agri_ortak.dart';

import '../../../../shared/providers/loadable_provider.dart';
import '../../../account/data/account_session.dart';
import '../../data/repositories/notification_repository.dart';

/// Bildirim listesi; ana sayfadaki rozet ve Bildirimler ekranı paylaşır.
class NotificationsProvider extends LoadableProvider<List<AppNotification>> {
  NotificationsProvider({
    required NotificationRepository notificationRepository,
    required AccountSession account,
  })  : _repository = notificationRepository,
        _account = account,
        _email = account.user?.email {
    account.addListener(_onAccountChanged);
  }

  final NotificationRepository _repository;
  final AccountSession _account;
  List<AppNotification> _items = const [];
  String? _email;

  /// Hesap veya okundu bilgisi değişince artar; daha önce istenmiş liste
  /// geç gelirse atılır.
  int _generation = 0;

  List<AppNotification> get items => _items;

  int get unreadCount => _items.where((item) => !item.isRead).length;

  void _onAccountChanged() {
    if (_account.user?.email == _email) return;
    _email = _account.user?.email;
    _generation++;
    // Önceki hesabın kişisel bildirimleri ekranda kalmasın.
    _items = const [];
    load();
  }

  /// Bildirim hemen okundu görünür. Kaydedilemezse sonraki yüklemede yeniden
  /// okunmamış olur; bunun için kullanıcı rahatsız edilmez.
  Future<void> markRead(AppNotification item) async {
    if (item.isRead) return;
    _setRead({item.id});
    try {
      await _repository.markRead(item);
    } on ApiException {
      return;
    }
  }

  /// Başarısızlıkta [ApiException] atar.
  Future<void> markAllRead() async {
    final List<AppNotification> previous = _items;
    _setRead({for (final item in previous) item.id});
    final int generation = _generation;
    try {
      await _repository.markAllRead(previous);
    } on ApiException {
      if (generation == _generation) {
        _items = previous;
        notifyListeners();
      }
      rethrow;
    }
  }

  void _setRead(Set<int> ids) {
    _generation++;
    _items = [
      for (final item in _items) ids.contains(item.id) ? item.asRead() : item,
    ];
    notifyListeners();
  }

  @override
  String get loadErrorMessage => 'Bildirimler yüklenemedi.';

  @override
  Future<List<AppNotification>> fetch() async {
    final int generation = _generation;
    final List<AppNotification> items = await _repository.fetch();
    if (generation == _generation) _items = items;
    return items;
  }

  @override
  void dispose() {
    _account.removeListener(_onAccountChanged);
    super.dispose();
  }
}
