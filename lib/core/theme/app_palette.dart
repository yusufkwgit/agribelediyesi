import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Açık ve koyu temada farklılaşan renkler.
///
/// Widget'lar zemin, kenarlık ve metin renklerini [AppColors] yerine buradan
/// (`context.palette`) okur; böylece tema değişince ekran da değişir.
/// Lacivert-mavi degradeli kartlar gibi her iki temada da aynı kalan alanlar
/// doğrudan [AppColors] kullanmaya devam eder.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceLow,
    required this.surfaceHigh,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.outline,
    required this.brand,
    required this.onBrand,
    required this.brandText,
    required this.accent,
    required this.accentContainer,
    required this.success,
    required this.warning,
    required this.error,
  });

  /// Sayfa zemini.
  final Color background;

  /// Kart ve buton zemini.
  final Color surface;
  final Color surfaceLow;
  final Color surfaceHigh;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color outline;

  /// Seçili filtre, vurgulu kart gibi dolgu alanları.
  final Color brand;

  /// [brand] zemin üzerindeki metin ve ikon rengi.
  final Color onBrand;

  /// Lacivert başlık ve seçili metin rengi.
  final Color brandText;

  /// Mavi ikon, bağlantı ve rozet metni.
  final Color accent;

  /// [accent] ile kullanılan açık zemin.
  final Color accentContainer;
  final Color success;
  final Color warning;
  final Color error;

  static const AppPalette light = AppPalette(
    background: AppColors.background,
    surface: AppColors.white,
    surfaceLow: AppColors.surfaceLow,
    surfaceHigh: AppColors.surfaceHigh,
    border: AppColors.border,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    outline: AppColors.outline,
    brand: AppColors.navy,
    onBrand: AppColors.white,
    brandText: AppColors.navy,
    accent: AppColors.blue,
    accentContainer: AppColors.blueContainer,
    success: AppColors.success,
    warning: AppColors.warning,
    error: AppColors.error,
  );

  static const AppPalette dark = AppPalette(
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    surfaceLow: AppColors.darkSurfaceLow,
    surfaceHigh: AppColors.darkSurfaceHigh,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    outline: AppColors.darkOutline,
    brand: AppColors.blue,
    onBrand: AppColors.white,
    brandText: AppColors.navyLight,
    accent: AppColors.blueLight,
    accentContainer: AppColors.darkBlueContainer,
    success: AppColors.darkSuccess,
    warning: AppColors.darkWarning,
    error: AppColors.darkError,
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceLow: mix(surfaceLow, other.surfaceLow),
      surfaceHigh: mix(surfaceHigh, other.surfaceHigh),
      border: mix(border, other.border),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      outline: mix(outline, other.outline),
      brand: mix(brand, other.brand),
      onBrand: mix(onBrand, other.onBrand),
      brandText: mix(brandText, other.brandText),
      accent: mix(accent, other.accent),
      accentContainer: mix(accentContainer, other.accentContainer),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      error: mix(error, other.error),
    );
  }
}

/// `context.palette` kısayolu.
extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
