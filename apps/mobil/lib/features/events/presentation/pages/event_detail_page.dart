import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../shared/widgets/article_page.dart';
import '../../data/repositories/event_repository.dart';
import '../widgets/event_info.dart';

/// Etkinliğin zamanını, yerini ve açıklamasını gösterir.
class EventDetailPage extends StatelessWidget {
  const EventDetailPage({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) {
    return ArticlePage(
      title: 'Etkinlik Detayı',
      fallbackRoute: AppRoutes.events,
      errorMessage: 'Etkinlik yüklenemedi.',
      missingMessage: 'Bu etkinlik yayında değil.',
      load: () async {
        final Event? item =
            await context.read<EventRepository>().findById(eventId);
        if (item == null) return null;
        return Article(
          category: item.category.label,
          date: item.startsAt,
          title: item.title,
          content: item.content,
          image: item.image,
          details: EventInfo(event: item, showTime: true),
        );
      },
    );
  }
}
