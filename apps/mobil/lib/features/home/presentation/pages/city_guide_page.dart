import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/navigation_tile.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/home_content.dart';
import '../../data/models/home_shortcut.dart';

/// "Şehir" sekmesi: belediye modülleri ve "Ağrı'yı Tanıyın" bağlantıları.
class CityGuidePage extends StatelessWidget {
  const CityGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Şehir')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.pageMargin),
        children: [
          ..._tiles(context, HomeContent.cityGuide),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: "Ağrı'yı Tanıyın"),
          const SizedBox(height: AppSpacing.md),
          ..._tiles(context, HomeContent.aboutCity),
        ],
      ),
    );
  }

  List<Widget> _tiles(BuildContext context, List<HomeShortcut> items) => [
        for (final HomeShortcut item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: NavigationTile(
              icon: item.icon,
              title: item.title,
              subtitle: item.subtitle,
              onTap: () => context.push(item.route),
            ),
          ),
      ];
}
