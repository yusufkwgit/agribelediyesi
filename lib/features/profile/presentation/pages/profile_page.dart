import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/providers/theme_provider.dart';

/// "Profil" sekmesi. Hesap oluşturma ileride eklenecek; şimdilik uygulama
/// ayarlarını (tema) içerir.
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
          AppCard(
            child: Row(
              children: [
                const IconBox(
                    icon: Icons.person_outline, size: 56, iconSize: 30),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Misafir Kullanıcı', style: textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xs / 2),
                      Text(
                        'Profil oluşturma yakında eklenecek. Uygulamanın tüm '
                        'bölümlerini giriş yapmadan kullanabilirsiniz.',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
