import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';


/// Açık mavi (koyu temada koyu mavi) zemin üzerinde ikon gösteren kare kutu.
class IconBox extends StatelessWidget {
  const IconBox({
    super.key,
    required this.icon,
    this.size = 40,
    this.iconSize = 22,
    this.backgroundColor,
    this.iconColor,
  });

  final IconData icon;
  final double size;
  final double iconSize;

  /// Verilmezse temanın vurgu renkleri kullanılır.
  final Color? backgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? palette.accentContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: iconColor ?? palette.accent),
    );
  }
}
