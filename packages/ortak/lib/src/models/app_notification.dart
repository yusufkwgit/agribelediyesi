import 'package:flutter/material.dart';

import '../utils/turkey_time.dart';

/// Vatandaşın ayrı ayrı kapatabildiği konular; adlar API'dekilerle eşleşir.
enum NotificationCategory {
  whiteDesk('Beyaz Masa', Icons.support_agent_outlined),
  news('Haberler', Icons.newspaper_outlined),
  announcements('Duyurular', Icons.campaign_outlined),
  tenders('İhaleler', Icons.gavel_outlined);

  const NotificationCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Bildirime dokununca açılan yer; adlar API'dekilerle eşleşir.
enum NotificationTarget {
  request,
  news,
  announcement,
  tender,

  /// Dış web adresi.
  link;

  static NotificationTarget? parse(Object? json) =>
      json == null ? null : values.byName(json as String);
}

/// Vatandaşın uygulama içi bildirimi.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.createdAt,
    required this.title,
    required this.message,
    required this.category,
    this.target,
    this.targetId,
    this.url,
    this.trackingCode,
    this.isRead = false,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final String? url = json['url'] as String?;
    return AppNotification(
      id: json['id'] as int,
      createdAt: TurkeyTime.parse(json['createdAt'] as String),
      title: json['title'] as String,
      message: json['message'] as String,
      category: NotificationCategory.values.byName(json['category'] as String),
      target: NotificationTarget.parse(json['target']),
      targetId: json['targetId'] as String?,
      url: url == null ? null : Uri.parse(url),
      trackingCode: json['trackingCode'] as String?,
      isRead: json['isRead'] as bool,
    );
  }

  final int id;

  /// Türkiye saati.
  final DateTime createdAt;
  final String title;
  final String message;
  final NotificationCategory category;
  final NotificationTarget? target;

  /// Hedef haber, duyuru veya ihalenin kimliği.
  final String? targetId;
  final Uri? url;

  /// Yalnızca Beyaz Masa bildirimlerinde bulunur.
  final String? trackingCode;
  final bool isRead;

  AppNotification asRead() => AppNotification(
        id: id,
        createdAt: createdAt,
        title: title,
        message: message,
        category: category,
        target: target,
        targetId: targetId,
        url: url,
        trackingCode: trackingCode,
        isRead: true,
      );
}
