import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

/// Aynı liste ve formla yönetilen içerik modülleri.
enum ContentType {
  announcements(
    route: '/duyurular',
    apiPath: '/api/admin/announcements',
    plural: 'Duyurular',
    singular: 'Duyuru',
    icon: Icons.campaign_outlined,
    hasImage: false,
  ),
  news(
    route: '/haberler',
    apiPath: '/api/admin/news',
    plural: 'Haberler',
    singular: 'Haber',
    icon: Icons.newspaper_outlined,
    hasImage: true,
  ),
  events(
    route: '/etkinlikler',
    apiPath: '/api/admin/events',
    plural: 'Etkinlikler',
    singular: 'Etkinlik',
    icon: Icons.event_outlined,
    hasImage: true,
    hasSchedule: true,
  ),
  tenders(
    route: '/ihaleler',
    apiPath: '/api/admin/tenders',
    plural: 'İhaleler',
    singular: 'İhale',
    icon: Icons.gavel_outlined,
    hasImage: false,
    hasTenderInfo: true,
  );

  const ContentType({
    required this.route,
    required this.apiPath,
    required this.plural,
    required this.singular,
    required this.icon,
    required this.hasImage,
    this.hasSchedule = false,
    this.hasTenderInfo = false,
  });

  final String route;
  final String apiPath;
  final String plural;
  final String singular;
  final IconData icon;
  final bool hasImage;

  /// Özet yerine zaman ve yer bilgisi girilir.
  final bool hasSchedule;

  /// Kategori ve tam metin yerine ihale bilgileri ve resmi bağlantı girilir.
  final bool hasTenderInfo;

  /// Cümle içinde kullanılan ad. Dart "İ" harfini doğru küçültmez.
  String get singularLower => singular.replaceAll('İ', 'i').toLowerCase();

  /// API'deki kategori adı → ekranda görünen ad. Kategorisizse boştur.
  Map<String, String> get categories => switch (this) {
        announcements => {
            for (final AnnouncementCategory c in AnnouncementCategory.values)
              c.name: c.label,
          },
        news => {
            for (final NewsCategory c in NewsCategory.values) c.name: c.label,
          },
        events => {
            for (final EventCategory c in EventCategory.values) c.name: c.label,
          },
        tenders => const {},
      };
}
