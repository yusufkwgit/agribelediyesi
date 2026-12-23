import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/widgets/module_header.dart';

/// Modül liste sayfalarının ortak iskeleti: üst çubuk ve
/// kaydırılabilir içerik.
class ModulePage extends StatelessWidget {
  const ModulePage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle = AppConstants.appName,
    this.onRefresh,
    this.fallbackRoute = AppRoutes.city,
  });

  final String title;
  final String subtitle;

  /// Verilmezse aşağı çekerek yenileme kapalıdır (sabit içerikli sayfalar).
  final RefreshCallback? onRefresh;

  /// Geri dönülecek sayfa yoksa geri butonunun açacağı sayfa yolu.
  final String fallbackRoute;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final Widget list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.lg,
        AppSpacing.pageMargin,
        AppSpacing.xl,
      ),
      children: children,
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ModuleHeader(
              title: title,
              subtitle: subtitle,
              onBack: () =>
                  context.canPop() ? context.pop() : context.go(fallbackRoute),
            ),
            Expanded(
              child: onRefresh == null
                  ? list
                  : RefreshIndicator(onRefresh: onRefresh!, child: list),
            ),
          ],
        ),
      ),
    );
  }
}
