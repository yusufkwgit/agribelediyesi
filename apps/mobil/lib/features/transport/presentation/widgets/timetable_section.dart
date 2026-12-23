import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/category_filter_bar.dart';
import '../../../../core/widgets/info_bar.dart';
import '../../../../core/widgets/list_status.dart';
import '../../data/models/bus_line.dart';
import '../../data/models/bus_timetable.dart';
import '../providers/transport_provider.dart';
import 'sample_data_note.dart';

/// "Sefer Saatleri" sekmesi: hat ve gün seçimi ile kalkış saatleri.
class TimetableSection extends StatelessWidget {
  const TimetableSection({super.key});

  @override
  Widget build(BuildContext context) {
    final TransportProvider provider = context.watch<TransportProvider>();
    final BusLine? line = provider.selectedLine;

    if (line == null || provider.errorMessage != null) {
      return ListStatus(
        isLoading: provider.isLoading,
        errorMessage: provider.errorMessage,
        emptyMessage: 'Sefer bilgisi bulunmuyor.',
        onRetry: provider.load,
      );
    }

    final List<String> departures = line.timetable.departuresOn(provider.day);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CategoryFilterBar<BusLine>(
          options: provider.lines,
          labelOf: (line) => '${line.code} ${line.name}',
          selected: line,
          showAll: false,
          onSelected: (line) {
            if (line != null) provider.selectLine(line);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        SegmentedButton<ServiceDay>(
          segments: [
            for (final ServiceDay day in ServiceDay.values)
              ButtonSegment(value: day, label: Text(day.label)),
          ],
          selected: {provider.day},
          showSelectedIcon: false,
          onSelectionChanged: (days) => provider.selectDay(days.single),
          style: SegmentedButton.styleFrom(
            backgroundColor: context.palette.surface,
            foregroundColor: context.palette.textSecondary,
            selectedBackgroundColor: context.palette.accentContainer,
            selectedForegroundColor: context.palette.brandText,
            side: BorderSide(color: context.palette.border),
            textStyle: AppTextStyles.labelLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        InfoBar(
          label: line.stops.isEmpty
              ? line.name
              : '${line.stops.first.name} kalkışlı',
          info: '${departures.length} sefer',
        ),
        const SizedBox(height: AppSpacing.md),
        if (departures.isEmpty)
          ListStatus(
            isLoading: false,
            errorMessage: null,
            emptyMessage: '${provider.day.label} sefer bulunmuyor.',
            onRetry: provider.load,
          )
        else
          AppCard(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final String time in departures) _DepartureTime(time),
              ],
            ),
          ),
        const SampleDataNote(),
      ],
    );
  }
}

class _DepartureTime extends StatelessWidget {
  const _DepartureTime(this.time);

  final String time;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: context.palette.surfaceLow,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        time,
        style: AppTextStyles.numeric.copyWith(
          color: context.palette.textPrimary,
        ),
      ),
    );
  }
}
