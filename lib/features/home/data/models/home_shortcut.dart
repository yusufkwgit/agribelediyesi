import 'package:flutter/widgets.dart';

/// Ana sayfada ve şehir rehberinde gösterilen kısayol (hizmet kartı).
class HomeShortcut {
  const HomeShortcut({
    required this.slug,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    this.opensTab = false,
  });

  final String slug;
  final String title;
  final String subtitle;
  final IconData icon;

  /// Kısayola dokunulduğunda açılacak sayfa yolu.
  final String route;

  /// `true` ise sayfa üst üste açılmaz, ilgili alt menü sekmesine geçilir.
  final bool opensTab;
}
