import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/models/event.dart';
import '../../data/repositories/event_repository.dart';
import '../providers/events_provider.dart';
import '../widgets/event_tile.dart';
import '../widgets/featured_event_card.dart';

/// Etkinlikler ekranı: en yakın etkinlik ve "Yaklaşan Etkinlikler" listesi.
class EventsPage extends StatelessWidget {
  const EventsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<EventsProvider>(
      create: (context) => EventsProvider(
        eventRepository: context.read<EventRepository>(),
      )..loadEvents(),
      child: const _EventsView(),
    );
  }
}

class _EventsView extends StatelessWidget {
  const _EventsView();

  @override
  Widget build(BuildContext context) {
    final EventsProvider provider = context.watch<EventsProvider>();
    final List<Event> events = provider.events;

    return ModulePage(
      title: 'Etkinlikler',
      subtitle: 'Kültür, Sanat & Buluşmalar',
      onRefresh: provider.loadEvents,
      children: [
        if (provider.errorMessage != null || events.isEmpty)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: 'Yaklaşan etkinlik bulunmuyor.',
            onRetry: provider.loadEvents,
          )
        else ...[
          FeaturedEventCard(event: events.first),
          if (events.length > 1) ...[
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(title: 'Yaklaşan Etkinlikler'),
          ],
          for (final Event event in events.skip(1)) ...[
            const SizedBox(height: AppSpacing.md),
            EventTile(event: event),
          ],
        ],
      ],
    );
  }
}
