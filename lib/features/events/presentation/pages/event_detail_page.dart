import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../shared/widgets/detail_placeholder_page.dart';
import '../../data/repositories/event_repository.dart';

/// Etkinlik Detayı ekranı (yer tutucu).
class EventDetailPage extends StatelessWidget {
  const EventDetailPage({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) {
    return DetailPlaceholderPage(
      title: 'Etkinlik Detayı',
      message: 'Etkinliğin ayrıntıları yakında bu ekranda yer alacaktır.',
      loadItemTitle: () async =>
          (await context.read<EventRepository>().findById(eventId))?.title,
    );
  }
}
