import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/app_language.dart';

/// Alt gezinme çubuğunu barındıran ana iskelet. Her sekme kendi gezinme
/// geçmişini korur ([StatefulShellRoute.indexedStack]).
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  /// Ortadaki vurgulu sekmenin sırası.
  static const int _qrIndex = 2;

  static List<NavigationDestination> _destinations(
          BuildContext context, bool isDark) =>
      [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: context.tr('Ana Sayfa'),
        ),
        NavigationDestination(
          icon: Icon(Icons.campaign_outlined),
          selectedIcon: Icon(Icons.campaign),
          label: context.tr('Beyaz Masa'),
        ),
        NavigationDestination(
          icon: const _QrIcon(color: AppColors.blue),
          // Koyu temada lacivert daire zeminde kaybolmasın diye gök mavisi.
          selectedIcon: _QrIcon(
            color: isDark ? AppColors.skyBlue : AppColors.navy,
          ),
          label: context.tr('QR Okut'),
        ),
        NavigationDestination(
          icon: Icon(Icons.location_city_outlined),
          selectedIcon: Icon(Icons.location_city),
          label: context.tr('Şehir'),
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: context.tr('Profil'),
        ),
      ];

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      // Aktif sekmeye tekrar dokunulursa sekmenin ilk sayfasına dön.
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.palette.border)),
        ),
        child: NavigationBar(
          // Yuvarlak ikonun arkasında ayrıca seçim göstergesi çizilmez.
          indicatorColor: navigationShell.currentIndex == _qrIndex
              ? Colors.transparent
              : null,
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _onDestinationSelected,
          destinations: _destinations(context, isDark),
        ),
      ),
    );
  }
}

/// Alt menünün ortasındaki, diğerlerinden büyük yuvarlak QR ikonu.
///
/// Etiketlerin hizası bozulmasın diye standart ikon alanı kadar yer kaplar,
/// fazlası çubuğun üst kenarından taşar.
class _QrIcon extends StatelessWidget {
  const _QrIcon({required this.color});

  static const double _slotHeight = 32;
  static const double _size = 48;

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _size,
      height: _slotHeight,
      child: OverflowBox(
        alignment: Alignment.bottomCenter,
        maxHeight: _size,
        child: Container(
          width: _size,
          height: _size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            // Halka, alt menü zemininin renginde.
            border: Border.all(color: context.palette.surface, width: 3),
          ),
          child: const Icon(
            Icons.qr_code_2,
            size: 28,
            color: AppColors.white,
          ),
        ),
      ),
    );
  }
}
