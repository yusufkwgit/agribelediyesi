import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/navigation_tile.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/providers/theme_provider.dart';
import '../../../account/presentation/widgets/account_section.dart';

/// "Profil" sekmesi: vatandaş hesabı, bildirim tercihleri, ulaşım kartı
/// prototipi ve uygulama ayarları (tema).
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ThemeProvider themeProvider = context.watch<ThemeProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.pageMargin),
        children: [
          const AccountSection(),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: 'Bildirimler'),
          const SizedBox(height: AppSpacing.sm),
          NavigationTile(
            icon: Icons.notifications_outlined,
            title: 'Bildirim Tercihleri',
            subtitle: 'Beyaz Masa, haber, duyuru ve ihaleler',
            onTap: () => context.push(AppRoutes.notificationPreferences),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: 'Ulaşım Kartı'),
          const SizedBox(height: AppSpacing.sm),
          NavigationTile(
            icon: Icons.qr_code_2,
            title: 'QR ve Ulaşım Kartım',
            subtitle: 'Prototip, örnek veriyle çalışır',
            onTap: () => context.go(AppRoutes.qr),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: 'Görünüm'),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              value: themeProvider.isDark,
              onChanged: themeProvider.setDark,
              secondary: Icon(
                themeProvider.isDark
                    ? Icons.dark_mode
                    : Icons.dark_mode_outlined,
                color: context.palette.accent,
              ),
              title: Text('Koyu Tema', style: textTheme.titleMedium),
              subtitle: Text(
                'Lacivert tonlarında koyu görünüm',
                style: textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
