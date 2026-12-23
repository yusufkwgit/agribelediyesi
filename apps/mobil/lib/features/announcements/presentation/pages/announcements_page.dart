import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/category_filter_bar.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/models/announcement.dart';
import '../../data/repositories/announcement_repository.dart';
import '../providers/announcements_provider.dart';
import '../widgets/announcement_tile.dart';

/// Duyurular ekranı. Filtre ve arama durumu sayfayla birlikte yaşar.
class AnnouncementsPage extends StatelessWidget {
  const AnnouncementsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AnnouncementsProvider>(
      create: (context) => AnnouncementsProvider(
        announcementRepository: context.read<AnnouncementRepository>(),
      )..loadAnnouncements(),
      child: const _AnnouncementsView(),
    );
  }
}

class _AnnouncementsView extends StatelessWidget {
  const _AnnouncementsView();

  @override
  Widget build(BuildContext context) {
    final AnnouncementsProvider provider =
        context.watch<AnnouncementsProvider>();
    final List<Announcement> announcements = provider.visibleAnnouncements;

    return ModulePage(
      title: 'Duyurular',
      subtitle: 'Resmi İlan ve Bilgilendirmeler',
      onRefresh: provider.loadAnnouncements,
      children: [
        AppSearchBar(
          hintText: 'Duyuru veya ilan ara...',
          onChanged: provider.search,
        ),
        const SizedBox(height: AppSpacing.sm),
        CategoryFilterBar<AnnouncementFilter>(
          options: AnnouncementFilter.values,
          labelOf: (filter) => filter.label,
          selected: provider.selectedFilter,
          onSelected: provider.selectFilter,
        ),
        if (provider.errorMessage != null || announcements.isEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: provider.isFiltering
                ? 'Aramanıza uygun duyuru bulunamadı.'
                : 'Henüz duyuru bulunmuyor.',
            onRetry: provider.loadAnnouncements,
          ),
        ] else
          for (final Announcement item in announcements) ...[
            const SizedBox(height: AppSpacing.md),
            AnnouncementTile(announcement: item, showSummary: true),
          ],
      ],
    );
  }
}
