import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import '../../../../shared/utils/calendar_launcher.dart';

/// Etkinliğin yeri; [showTime] verilirse zamanı da gösterilir.
class EventInfo extends StatelessWidget {
  const EventInfo({super.key, required this.event, this.showTime = false});

  final Event event;
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTime) ...[
          _InfoRow(
            icon: Icons.schedule_outlined,
            text: DateFormatter.range(event.startsAt, event.endsAt),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        _InfoRow(icon: Icons.location_on_outlined, text: event.venue),
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          onPressed: () => CalendarLauncher.addEvent(
            context,
            title: event.title,
            startsAt: event.startsAt,
            endsAt: event.endsAt,
            location: event.venue,
          ),
          child: const Text('Takvime Ekle'),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: context.palette.textSecondary),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }
}
