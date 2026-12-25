import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../shared/widgets/article_page.dart';
import '../../data/repositories/announcement_repository.dart';

/// Duyurunun tam metnini gösterir.
class AnnouncementDetailPage extends StatelessWidget {
  const AnnouncementDetailPage({super.key, required this.announcementId});

  final String announcementId;

  @override
  Widget build(BuildContext context) {
    return ArticlePage(
      title: 'Duyuru Detayı',
      fallbackRoute: AppRoutes.announcements,
      errorMessage: 'Duyuru yüklenemedi.',
      missingMessage: 'Bu duyuru yayında değil.',
      load: () async {
        final Announcement? item = await context
            .read<AnnouncementRepository>()
            .findById(announcementId);
        if (item == null) return null;
        return Article(
          category: item.category.label,
          date: item.publishedAt,
          title: item.title,
          summary: item.summary,
          content: item.content,
        );
      },
    );
  }
}
