import 'package:flutter/material.dart';

import '../constants/app_dimens.dart';
import '../theme/app_palette.dart';
import 'icon_box.dart';

/// Henüz geliştirilmemiş ekranlar için ortak yer tutucu sayfa.
///
/// [showAppBar] `false` verildiğinde alt menü sekmelerinde olduğu gibi geri
/// butonu olmayan, yalnızca başlık gösteren bir görünüm üretir.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key,
    required this.title,
    required this.icon,
    this.description,
    this.showAppBar = true,
  });

  final String title;
  final IconData icon;
  final String? description;
  final bool showAppBar;

  static const String defaultDescription =
      'Bu bölüm geliştirme aşamasındadır ve yakında hizmete açılacaktır.';

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        automaticallyImplyLeading: showAppBar,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconBox(icon: icon, size: 72, iconSize: 36),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                style: textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                description ?? defaultDescription,
                style: textTheme.bodyMedium?.copyWith(
                  color: context.palette.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
