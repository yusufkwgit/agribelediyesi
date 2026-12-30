import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../announcements/presentation/widgets/announcement_tile.dart';
import '../providers/home_provider.dart';

/// "Güncel Duyurular" bölümü.
class AnnouncementsSection extends StatelessWidget {
  const AnnouncementsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final HomeProvider provider = context.watch<HomeProvider>();

    final Widget content;
    if (provider.isLoading && provider.announcements.isEmpty) {
      content = const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (provider.errorMessage != null) {
      content = AppCard(
        onTap: provider.loadAnnouncements,
        child: Text(
          '${context.tr(provider.errorMessage!)} '
          '${context.tr('Tekrar denemek için dokunun.')}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    } else if (provider.announcements.isEmpty) {
      content = Text(
        context.tr('Henüz duyuru bulunmuyor.'),
        style: Theme.of(context).textTheme.bodySmall,
      );
    } else {
      content = Column(
        children: [
          for (int i = 0; i < provider.announcements.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            AnnouncementTile(announcement: provider.announcements[i]),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: context.tr('Güncel Duyurular'),
          actionLabel: context.tr('Arşiv'),
          onAction: () => context.push(AppRoutes.announcements),
        ),
        const SizedBox(height: AppSpacing.sm),
        content,
      ],
    );
  }
}
