import 'package:flutter/material.dart';

import '../features/auth/panel_user.dart';
import '../features/content/content_type.dart';

/// Sayfa adresleri.
abstract final class PanelRoutes {
  static const String users = '/kullanicilar';
  static const String newUser = '$users/yeni';
  static String user(String id) => '$users/$id';

  static String newItem(ContentType type) => '${type.route}/yeni';
  static String item(ContentType type, String id) => '${type.route}/$id';
}

/// Menüdeki bölüm.
typedef PanelSection = ({String route, String label, IconData icon});

/// Kullanıcının görebildiği bölümler.
List<PanelSection> sectionsFor(PanelUser user) => [
      if (user.canManageContent)
        for (final ContentType type in ContentType.values)
          (route: type.route, label: type.plural, icon: type.icon),
      if (user.canManageUsers)
        (
          route: PanelRoutes.users,
          label: 'Kullanıcılar',
          icon: Icons.group_outlined,
        ),
    ];
