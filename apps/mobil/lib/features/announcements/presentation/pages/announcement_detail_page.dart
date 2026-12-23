import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../shared/widgets/category_date_row.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/repositories/announcement_repository.dart';

/// Duyurunun tam metnini gösterir.
class AnnouncementDetailPage extends StatefulWidget {
  const AnnouncementDetailPage({super.key, required this.announcementId});

  final String announcementId;

  @override
  State<AnnouncementDetailPage> createState() => _AnnouncementDetailPageState();
}

class _AnnouncementDetailPageState extends State<AnnouncementDetailPage> {
  late Future<Announcement?> _announcement = _load();

  Future<Announcement?> _load() =>
      context.read<AnnouncementRepository>().findById(widget.announcementId);

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return ModulePage(
      title: 'Duyuru Detayı',
      fallbackRoute: AppRoutes.announcements,
      children: [
        FutureBuilder<Announcement?>(
          future: _announcement,
          builder: (context, snapshot) {
            final Announcement? item = snapshot.data;
            final bool isLoading =
                snapshot.connectionState != ConnectionState.done;
            if (item == null || isLoading) {
              return ListStatus(
                isLoading: isLoading,
                errorMessage: !isLoading && snapshot.hasError
                    ? 'Duyuru yüklenemedi.'
                    : null,
                emptyMessage: 'Bu duyuru yayında değil.',
                onRetry: () => setState(() {
                  _announcement = _load();
                }),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CategoryDateRow(
                  category: item.category.label,
                  date: item.publishedAt,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(item.title, style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                Text(item.summary, style: textTheme.titleMedium),
                if (item.content.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  SelectableText(item.content, style: textTheme.bodyMedium),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
