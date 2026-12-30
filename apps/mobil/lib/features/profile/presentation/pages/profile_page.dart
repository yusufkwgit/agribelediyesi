import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/localization/app_language.dart';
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
    final LanguageProvider languageProvider = context.watch<LanguageProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Profil'))),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.pageMargin),
        children: [
          const AccountSection(),
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(title: context.tr('Bildirimler')),
          const SizedBox(height: AppSpacing.sm),
          NavigationTile(
            icon: Icons.notifications_outlined,
            title: context.tr('Bildirim Tercihleri'),
            subtitle: context.tr('Beyaz Masa, haber, duyuru ve ihaleler'),
            onTap: () => context.push(AppRoutes.notificationPreferences),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(title: context.tr('Ulaşım Kartı')),
          const SizedBox(height: AppSpacing.sm),
          NavigationTile(
            icon: Icons.qr_code_2,
            title: context.tr('QR ve Ulaşım Kartım'),
            subtitle: context.tr('Prototip, örnek veriyle çalışır'),
            onTap: () => context.go(AppRoutes.qr),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(title: context.tr('Görünüm')),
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
              title:
                  Text(context.tr('Koyu Tema'), style: textTheme.titleMedium),
              subtitle: Text(
                context.tr('Lacivert tonlarında koyu görünüm'),
                style: textTheme.bodySmall,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          // İki dilde de aynı yazar; yanlış dil seçen geri dönebilsin.
          const SectionHeader(title: 'Dil / Ziman'),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final AppLanguage language in AppLanguage.values)
                  RadioListTile<AppLanguage>(
                    value: language,
                    groupValue: languageProvider.language,
                    onChanged: (value) => languageProvider.select(value!),
                    title: Text(language.label, style: textTheme.titleMedium),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.tr(
              'Kürtçe çeviri sürüyor; çevrilmemiş bölümler Türkçe görünür.',
            ),
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
