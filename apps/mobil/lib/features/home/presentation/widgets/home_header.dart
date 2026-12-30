import 'dart:async';

import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../shared/providers/theme_provider.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';

/// Logo, kurum adı, koyu mod ve bildirim butonlarından oluşan kurumsal üst
/// çubuk.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageMargin,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: context.palette.background,
        border: Border(bottom: BorderSide(color: context.palette.border)),
      ),
      child: Row(
        children: [
          const AppLogo(),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppConstants.appName, style: textTheme.titleLarge),
                Text(context.tr(AppConstants.appSlogan),
                    style: textTheme.bodySmall),
              ],
            ),
          ),
          const _ThemeButton(),
          const SizedBox(width: AppSpacing.sm),
          const _NotificationButton(),
        ],
      ),
    );
  }
}

/// Açık ve koyu tema arasında geçiş yapar.
class _ThemeButton extends StatelessWidget {
  const _ThemeButton();

  @override
  Widget build(BuildContext context) {
    final ThemeProvider themeProvider = context.watch<ThemeProvider>();
    final bool isDark = themeProvider.isDark;

    return IconButton(
      onPressed: themeProvider.toggle,
      tooltip: isDark
          ? context.tr('Açık temaya geç')
          : context.tr('Koyu temaya geç'),
      icon: Icon(
        isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        size: 20,
      ),
      style: IconButton.styleFrom(
        backgroundColor: context.palette.surface,
        foregroundColor: context.palette.textPrimary,
        fixedSize: const Size(40, 40),
        side: BorderSide(color: context.palette.border),
      ),
    );
  }
}

/// Uygulama açıkken okunmamış sayısını düzenli olarak yeniler.
class _NotificationButton extends StatefulWidget {
  const _NotificationButton();

  @override
  State<_NotificationButton> createState() => _NotificationButtonState();
}

class _NotificationButtonState extends State<_NotificationButton> {
  static const Duration _refreshInterval = Duration(minutes: 1);

  late final Timer _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _timer = Timer.periodic(_refreshInterval, (_) {
      // Arka planda boşuna istek gönderilmez.
      final AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
      if (state == null || state == AppLifecycleState.resumed) _refresh();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _refresh() => context.read<NotificationsProvider>().load();

  @override
  Widget build(BuildContext context) {
    final int count = context.select<NotificationsProvider, int>(
      (provider) => provider.unreadCount,
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: () => context.push(AppRoutes.notifications),
          tooltip: count > 0
              ? context.tr('{sayi} okunmamış bildirim', {'sayi': count})
              : context.tr('Bildirimler'),
          icon: const Icon(Icons.notifications_outlined, size: 20),
          style: IconButton.styleFrom(
            backgroundColor: context.palette.surface,
            foregroundColor: context.palette.textPrimary,
            fixedSize: const Size(40, 40),
            side: BorderSide(color: context.palette.border),
          ),
        ),
        if (count > 0)
          Positioned(
            top: -2,
            right: -2,
            child: IgnorePointer(
              child: Container(
                constraints: const BoxConstraints(minWidth: 20),
                height: 20,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.error,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  count > 99 ? '99+' : '$count',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
