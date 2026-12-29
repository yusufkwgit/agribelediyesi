import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

/// Panelin görünümü: ortak temanın üzerine logodaki lacivert ve kırmızı.
///
/// Kırmızı hata ve silme rengiyle karışmasın diye yalnızca şeritte kullanılır.
abstract final class PanelTheme {
  /// Logodaki halkanın rengi.
  static const Color red = Color(0xFFB41612);

  static final ThemeData light = _build(AppTheme.light, AppPalette.light);
  static final ThemeData dark = _build(AppTheme.dark, AppPalette.dark);

  static ThemeData _build(ThemeData base, AppPalette palette) {
    final TextStyle label = base.textTheme.labelMedium!;
    IconThemeData icon(bool isSelected) =>
        IconThemeData(color: isSelected ? palette.onBrand : palette.outline);
    TextStyle text(bool isSelected) => label.copyWith(
          color: isSelected ? palette.brandText : palette.textSecondary,
          fontWeight: isSelected ? FontWeight.w700 : null,
        );

    return base.copyWith(
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.white,
        titleTextStyle:
            base.textTheme.titleLarge!.copyWith(color: AppColors.white),
        shape: const Border(bottom: BorderSide(color: red, width: 3)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: palette.surface,
        indicatorColor: palette.brand,
        selectedIconTheme: icon(true),
        unselectedIconTheme: icon(false),
        selectedLabelTextStyle: text(true),
        unselectedLabelTextStyle: text(false),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: palette.surface,
        indicatorColor: palette.brand,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => icon(states.contains(WidgetState.selected)),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          // Çekmecede etiket, seçim renginin üzerinde durur.
          (states) => base.textTheme.labelLarge!.copyWith(
            color: states.contains(WidgetState.selected)
                ? palette.onBrand
                : palette.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// Belediye logosu. Dosyadaki beyaz kenar payı kırpılır.
class PanelLogo extends StatelessWidget {
  const PanelLogo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
        child: SizedBox.square(
          dimension: size,
          child: Transform.scale(
            scale: 1.5,
            child: Image.asset(
              'assets/logo.png',
              semanticLabel: 'Ağrı Belediyesi logosu',
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      );
}
