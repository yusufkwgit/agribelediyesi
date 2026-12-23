import 'package:flutter/material.dart';

import 'app_dimens.dart';
import 'app_colors.dart';
import 'app_palette.dart';
import 'app_text_styles.dart';

/// Uygulamanın merkezi tema tanımı. Renkler [AppColors], yazı stilleri
/// [AppTextStyles] üzerinden gelir.
abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light, AppPalette.light);

  /// Lacivert-mavi paletin koyu tonlarıyla koyu tema.
  static ThemeData get dark => _build(Brightness.dark, AppPalette.dark);

  static ColorScheme _colorScheme(Brightness brightness, AppPalette p) {
    final bool isDark = brightness == Brightness.dark;
    return ColorScheme(
      brightness: brightness,
      primary: isDark ? AppColors.blue : AppColors.navy,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.navyDark,
      onPrimaryContainer: AppColors.white,
      secondary: p.accent,
      onSecondary: isDark ? AppColors.navyDark : AppColors.white,
      secondaryContainer: p.accentContainer,
      onSecondaryContainer: p.accent,
      tertiary: AppColors.skyBlue,
      onTertiary: AppColors.navyDark,
      error: p.error,
      onError: isDark ? AppColors.navyDark : AppColors.white,
      errorContainer:
          isDark ? AppColors.darkErrorContainer : AppColors.errorContainer,
      onErrorContainer: p.error,
      surface: p.background,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.surfaceLow,
      surfaceContainer: p.accentContainer,
      surfaceContainerHigh: p.surfaceHigh,
      outline: p.outline,
      outlineVariant: p.border,
    );
  }

  static TextTheme _textTheme(AppPalette p) {
    const TextTheme base = AppTextStyles.textTheme;
    return base
        .apply(bodyColor: p.textPrimary, displayColor: p.textPrimary)
        .copyWith(
          bodySmall: base.bodySmall?.copyWith(color: p.textSecondary),
        );
  }

  static ThemeData _build(Brightness brightness, AppPalette p) {
    final bool isDark = brightness == Brightness.dark;
    final TextTheme textTheme = _textTheme(p);
    final RoundedRectangleBorder buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );
    const EdgeInsets buttonPadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: _colorScheme(brightness, p),
      extensions: <ThemeExtension<dynamic>>[p],
      scaffoldBackgroundColor: p.background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        shape: Border(bottom: BorderSide(color: p.border)),
      ),
      dividerTheme: DividerThemeData(
        color: p.border,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: buttonShape,
          padding: buttonPadding,
          minimumSize: const Size(0, 40),
          textStyle: AppTextStyles.labelMedium,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: buttonShape,
          padding: buttonPadding,
          minimumSize: const Size(0, 40),
          foregroundColor: p.brandText,
          side: BorderSide(color: p.border),
          textStyle: AppTextStyles.labelMedium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          textStyle: AppTextStyles.labelMedium,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          minimumSize: const Size(0, 32),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        hintStyle: AppTextStyles.bodyMedium.copyWith(
          color: p.textSecondary,
        ),
        floatingLabelStyle: TextStyle(color: p.brandText),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        border: _inputBorder(p.border),
        enabledBorder: _inputBorder(p.border),
        focusedBorder: _inputBorder(p.brandText),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.accentContainer,
        elevation: 0,
        height: 68,
        // Beş sekmenin etiketi dar ekranda da tek satıra sığmalı.
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => AppTextStyles.labelSmall.copyWith(
            fontSize: 11,
            letterSpacing: 0,
            overflow: TextOverflow.ellipsis,
            color: states.contains(WidgetState.selected)
                ? p.brandText
                : p.textSecondary,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? p.brandText
                : p.textSecondary,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.all(p.border),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? p.surfaceHigh : AppColors.navyDark,
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.white,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.brand,
        foregroundColor: p.onBrand,
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: color),
      );
}
