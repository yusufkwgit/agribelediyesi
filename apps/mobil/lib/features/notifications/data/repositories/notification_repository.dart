import 'dart:math';

import 'package:agri_ortak/agri_ortak.dart';

import '../../../account/data/account_session.dart';
import '../notification_device_store.dart';

/// Bildirimler ve tercihler. Başarısızlık [ApiException] olarak yansır.
abstract interface class NotificationRepository {
  /// Yeniden eskiye sıralı bildirimler.
  Future<List<AppNotification>> fetch();

  Future<void> markRead(AppNotification item);

  /// Ekrandaki [items] bildirimlerinin hepsini okundu yapar.
  Future<void> markAllRead(List<AppNotification> items);

  /// Kapatılmış konular.
  Future<Set<NotificationCategory>> fetchMuted();

  Future<void> saveMuted(Set<NotificationCategory> muted);
}

/// Giriş yapan vatandaşın okundu bilgisi ve tercihleri hesabında, girişsiz
/// kullanıcınınki yalnızca cihazında tutulur.
class ApiNotificationRepository implements NotificationRepository {
  const ApiNotificationRepository(
    this._api, {
    required AccountSession account,
    NotificationDeviceStore store = const PreferencesNotificationStore(),
  })  : _account = account,
        _store = store;

  static const String _citizenPath = '/api/citizen/notifications';
  static const String _preferencesPath =
      '/api/citizen/notification-preferences';

  final ApiClient _api;
  final AccountSession _account;
  final NotificationDeviceStore _store;

  @override
  Future<List<AppNotification>> fetch() async {
    if (await _account.ensureReady()) {
      return _parse(await _account.send('GET', _citizenPath));
    }
    final List<AppNotification> items =
        _parse(await _api.send('GET', '/api/notifications'));
    final Set<int> read = await _store.readIds();
    final Set<NotificationCategory> muted = await _store.muted();
    return [
      for (final AppNotification item in items)
        if (!muted.contains(item.category))
          read.contains(item.id) ? item.asRead() : item,
    ];
  }

  @override
  Future<void> markRead(AppNotification item) async {
    if (await _account.ensureReady()) {
      await _account.send('PUT', '$_citizenPath/${item.id}/read');
    } else {
      await _store.saveReadIds({...await _store.readIds(), item.id});
    }
  }

  @override
  Future<void> markAllRead(List<AppNotification> items) async {
    if (items.isEmpty) return;
    final Set<int> ids = {for (final item in items) item.id};
    if (await _account.ensureReady()) {
      await _account.send(
        'POST',
        '$_citizenPath/read-all',
        body: {'upToId': ids.reduce(max)},
      );
    } else {
      await _store.saveReadIds({...await _store.readIds(), ...ids});
    }
  }

  @override
  Future<Set<NotificationCategory>> fetchMuted() async {
    if (!await _account.ensureReady()) return _store.muted();
    final Map<String, dynamic> json = await _account.send(
      'GET',
      _preferencesPath,
    ) as Map<String, dynamic>;
    return {
      for (final NotificationCategory category in NotificationCategory.values)
        if (json[category.name] == false) category,
    };
  }

  @override
  Future<void> saveMuted(Set<NotificationCategory> muted) async {
    if (!await _account.ensureReady()) return _store.saveMuted(muted);
    await _account.send(
      'PUT',
      _preferencesPath,
      body: {
        for (final NotificationCategory category in NotificationCategory.values)
          category.name: !muted.contains(category),
      },
    );
  }

  static List<AppNotification> _parse(Object? json) => [
        for (final Object? item
            in (json! as Map<String, dynamic>)['items'] as List<dynamic>)
          AppNotification.fromJson(item! as Map<String, dynamic>),
      ];
}

/// Testlerde kullanılan, bellekte tutulan bildirimler.
class MockNotificationRepository implements NotificationRepository {
  Set<NotificationCategory> _muted = {};

  List<AppNotification> _items = [
    AppNotification(
      id: 4,
      createdAt: DateTime(2026, 12, 21, 9),
      title: 'Talebiniz inceleniyor',
      message: 'BM-22222-22222 kodlu talebiniz incelemeye alındı.',
      category: NotificationCategory.whiteDesk,
      target: NotificationTarget.request,
      trackingCode: 'BM-22222-22222',
    ),
    AppNotification(
      id: 3,
      createdAt: DateTime(2026, 12, 17, 10),
      title: 'İçme suyu hattı yenilendi',
      message: 'Bölgedeki hat yenileme çalışmaları tamamlandı.',
      category: NotificationCategory.announcements,
      target: NotificationTarget.announcement,
      targetId: '1',
    ),
    AppNotification(
      id: 2,
      createdAt: DateTime(2026, 12, 16, 14, 30),
      title: 'Veznelerin çalışma saatleri',
      message: 'Vezneler hafta sonu kapalıdır.',
      category: NotificationCategory.announcements,
    ),
    AppNotification(
      id: 1,
      createdAt: DateTime(2026, 12, 15, 11),
      title: 'Yeni ihale ilanı',
      message: 'Yeni ihale ilanı yayımlandı.',
      category: NotificationCategory.tenders,
      isRead: true,
    ),
  ];

  @override
  Future<List<AppNotification>> fetch() async => [
        for (final item in _items)
          if (!_muted.contains(item.category)) item,
      ];

  @override
  Future<void> markRead(AppNotification item) => markAllRead([item]);

  @override
  Future<void> markAllRead(List<AppNotification> items) async {
    final Set<int> ids = {for (final item in items) item.id};
    _items = [
      for (final item in _items) ids.contains(item.id) ? item.asRead() : item,
    ];
  }

  @override
  Future<Set<NotificationCategory>> fetchMuted() async => _muted;

  @override
  Future<void> saveMuted(Set<NotificationCategory> muted) async =>
      _muted = muted;
}
