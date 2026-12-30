import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import '../features/auth/panel_user.dart';
import '../features/content/content_type.dart';

/// Sayfa adresleri.
abstract final class PanelRoutes {
  static const String home = '/';

  /// Listeleri belirli bir filtreyle açan adres parametresi.
  static const String filterParam = 'durum';
  static const String draftFilter = 'taslak';
  static const String overdueFilter = 'geciken';

  static const String users = '/kullanicilar';
  static const String newUser = '$users/yeni';
  static String user(String id) => '$users/$id';

  static const String auditLogs = '/islem-kayitlari';

  static const String notifications = '/bildirimler';
  static const String newNotification = '$notifications/yeni';

  static const String requests = '/beyaz-masa';
  static String requestsWith(String filter) => '$requests?$filterParam=$filter';
  static String request(String id) => '$requests/$id';

  static const String obituaries = '/vefat-ilanlari';
  static const String newObituary = '$obituaries/yeni';
  static String obituary(String id) => '$obituaries/$id';

  static const String neighborhoods = '/mahalle-durumu';
  static const String newNotice = '$neighborhoods/yeni';
  static String notice(String id) => '$neighborhoods/$id';

  static const String duties = '/nobetci-eczaneler';
  static String duty(DateTime date) =>
      '$duties/gun/${DateFormatter.isoDate(date)}';
  static const String dutyImport = '$duties/yukle';
  static const String pharmacies = '$duties/eczaneler';
  static const String newPharmacy = '$pharmacies/yeni';
  static String pharmacy(String id) => '$pharmacies/$id';

  static const String busRoutes = '/otobus-hatlari';
  static const String newBusRoute = '$busRoutes/yeni';
  static String busRoute(String id) => '$busRoutes/$id';

  static const String applicationGuides = '/basvuru-rehberi';
  static const String newApplicationGuide = '$applicationGuides/yeni';
  static String applicationGuide(String id) => '$applicationGuides/$id';

  static String drafts(ContentType type) =>
      '${type.route}?$filterParam=$draftFilter';
  static String newItem(ContentType type) => '${type.route}/yeni';
  static String item(ContentType type, String id) => '${type.route}/$id';
}

/// Menüdeki bölüm.
typedef PanelSection = ({String route, String label, IconData icon});

/// Kullanıcının görebildiği bölümler; hiç yetkisi yoksa boştur.
List<PanelSection> sectionsFor(PanelUser user) => [
      if (user.canManageContent || user.canManageRequests)
        (
          route: PanelRoutes.home,
          label: 'Ana Sayfa',
          icon: Icons.dashboard_outlined,
        ),
      if (user.canManageContent) ...[
        for (final ContentType type in ContentType.values)
          (route: type.route, label: type.plural, icon: type.icon),
        (
          route: PanelRoutes.obituaries,
          label: 'Vefat İlanları',
          icon: Icons.local_florist_outlined,
        ),
        (
          route: PanelRoutes.neighborhoods,
          label: 'Mahalle Durumu',
          icon: Icons.ac_unit,
        ),
        (
          route: PanelRoutes.duties,
          label: 'Eczaneler',
          icon: Icons.local_pharmacy_outlined,
        ),
        (
          route: PanelRoutes.busRoutes,
          label: 'Otobüs Hatları',
          icon: Icons.directions_bus_outlined,
        ),
        (
          route: PanelRoutes.applicationGuides,
          label: 'Başvuru Rehberi',
          icon: Icons.menu_book_outlined,
        ),
        (
          route: PanelRoutes.notifications,
          label: 'Bildirimler',
          icon: Icons.notifications_outlined,
        ),
      ],
      if (user.canManageRequests)
        (
          route: PanelRoutes.requests,
          label: 'Beyaz Masa',
          icon: Icons.support_agent_outlined,
        ),
      if (user.canManageUsers)
        (
          route: PanelRoutes.users,
          label: 'Kullanıcılar',
          icon: Icons.group_outlined,
        ),
      if (user.canViewAuditLogs)
        (
          route: PanelRoutes.auditLogs,
          label: 'İşlem Kayıtları',
          icon: Icons.history,
        ),
    ];
