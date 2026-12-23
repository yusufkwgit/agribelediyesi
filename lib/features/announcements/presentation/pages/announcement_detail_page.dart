import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../shared/widgets/detail_placeholder_page.dart';
import '../../data/repositories/announcement_repository.dart';

/// Duyuru Detayı ekranı (yer tutucu).
class AnnouncementDetailPage extends StatelessWidget {
  const AnnouncementDetailPage({super.key, required this.announcementId});

  final String announcementId;

  @override
  Widget build(BuildContext context) {
    return DetailPlaceholderPage(
      title: 'Duyuru Detayı',
      message: 'Duyurunun tam metni yakında bu ekranda yer alacaktır.',
      loadItemTitle: () async => (await context
              .read<AnnouncementRepository>()
              .findById(announcementId))
          ?.title,
    );
  }
}
