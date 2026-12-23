import 'package:flutter/material.dart';

import '../constants/app_dimens.dart';
import '../theme/app_palette.dart';

/// Tema yüzey renginde (açık temada beyaz), ince kenarlıklı ve dokunulabilir standart kart.
///
/// Ana sayfadaki hizmet kartları, duyuru satırları ve liste öğeleri bu
/// bileşeni temel alır.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.color,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  /// Verilmezse temanın kart zemini kullanılır.
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(AppRadius.lg);
    final AppPalette palette = context.palette;

    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      child: Material(
        color: color ?? palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: palette.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
