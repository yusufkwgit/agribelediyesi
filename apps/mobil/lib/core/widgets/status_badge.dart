import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';


/// Kategori veya durum bilgisini gösteren küçük hap şeklinde etiket.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String label;

  /// Verilmezse temanın vurgu renkleri kullanılır.
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor ?? palette.accentContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: foregroundColor ?? palette.accent,
        ),
      ),
    );
  }
}
