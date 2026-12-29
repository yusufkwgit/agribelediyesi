import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';

import '../auth/auth_session.dart';

/// Geçmişteki bildirim.
class SentNotification {
  const SentNotification({
    required this.id,
    required this.createdAt,
    required this.title,
    required this.message,
    required this.category,
    required this.target,
    required this.url,
    required this.sentBy,
    required this.isPersonal,
  });

  factory SentNotification.fromJson(Map<String, dynamic> json) =>
      SentNotification(
        id: json['id'] as int,
        createdAt: TurkeyTime.parse(json['createdAt'] as String),
        title: json['title'] as String,
        message: json['message'] as String,
        category:
            NotificationCategory.values.byName(json['category'] as String),
        target: NotificationTarget.parse(json['target']),
        url: json['url'] as String?,
        sentBy: json['sentBy'] as String?,
        isPersonal: json['isPersonal'] as bool,
      );

  final int id;

  /// Türkiye saati.
  final DateTime createdAt;
  final String title;
  final String message;
  final NotificationCategory category;
  final NotificationTarget? target;
  final String? url;

  /// Elle gönderen personel; otomatik bildirimde `null`.
  final String? sentBy;

  /// Tek bir vatandaşa gitmiştir; API kime gittiğini bildirmez.
  final bool isPersonal;
}

typedef SentNotificationPage = ({List<SentNotification> items, bool hasMore});

typedef NotificationDraft = ({
  String title,
  String message,
  NotificationCategory category,
  NotificationTarget? target,
  String? targetId,
  String? url,
});

/// Bildirim geçmişi ve elle gönderme. Bildirim gönderilince dinleyicilere haber
/// verir, böylece açık liste kendini yeniler.
class NotificationRepository extends ChangeNotifier {
  NotificationRepository(this._session);

  static const String _path = '/api/admin/notifications';

  final AuthSession _session;

  /// En yeni bildirim öncedir. [before] verilirse ondan eskileri döndürür.
  Future<SentNotificationPage> fetchPage({
    NotificationCategory? category,
    SentNotification? before,
  }) async {
    final Map<String, dynamic> json = await _session.send(
      'GET',
      _path,
      query: {
        if (category != null) 'category': category.name,
        if (before != null) 'before': '${before.id}',
      },
    ) as Map<String, dynamic>;
    return (
      items: [
        for (final Object? item in json['items'] as List<dynamic>)
          SentNotification.fromJson(item! as Map<String, dynamic>),
      ],
      hasMore: json['hasMore'] as bool,
    );
  }

  Future<void> send(NotificationDraft draft) async {
    await _session.send(
      'POST',
      _path,
      body: {
        'title': draft.title,
        'message': draft.message,
        'category': draft.category.name,
        'target': draft.target?.name,
        'targetId': draft.targetId,
        'url': draft.url,
      },
    );
    notifyListeners();
  }
}
