import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import 'pharmacy_repository.dart';

/// Önümüzdeki günlerin nöbet takvimi.
class DutyListPage extends StatefulWidget {
  const DutyListPage({super.key});

  @override
  State<DutyListPage> createState() => _DutyListPageState();
}

class _DutyListPageState extends State<DutyListPage> {
  static const int _dayCount = 31;

  /// Bu saate kadar önceki günün nöbeti sürdüğünden liste o günden başlar.
  static const Duration _handover = Duration(hours: 8);

  late final PharmacyRepository _repository =
      context.read<PharmacyRepository>();

  List<DateTime> _dates = const [];
  Map<String, DutyDay>? _days;
  Map<String, String> _names = const {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _repository.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final DateTime first = TurkeyTime.now().subtract(_handover);
    final List<DateTime> dates = [
      for (int i = 0; i < _dayCount; i++)
        DateTime.utc(first.year, first.month, first.day + i),
    ];
    try {
      final (List<AdminPharmacy> pharmacies, List<DutyDay> days) = await (
        _repository.fetchAll(),
        _repository.fetchDays(dates.first, dates.last),
      ).wait;
      if (!mounted) return;
      setState(() {
        _dates = dates;
        _names = {for (final p in pharmacies) p.id: p.details.name};
        _days = {for (final d in days) DateFormatter.isoDate(d.date): d};
        _error = null;
      });
    } on ParallelWaitError<Object?, Object?> {
      if (mounted) setState(() => _error = 'Nöbet listesi yüklenemedi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, DutyDay>? days = _days;

    return PanelScaffold(
      title: 'Nöbetçi Eczaneler',
      section: PanelRoutes.duties,
      body: RefreshIndicator(
        onRefresh: _load,
        child: PanelList(
          children: [
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                FilledButton.icon(
                  onPressed: () => context.go(PanelRoutes.dutyImport),
                  icon: const Icon(Icons.upload_file_outlined),
                  label: const Text("Excel'den yükle"),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.go(PanelRoutes.pharmacies),
                  icon: const Icon(Icons.local_pharmacy_outlined),
                  label: const Text('Eczane kayıtları'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (_error != null)
              StatusMessage(text: _error!, onRetry: _load)
            else if (days == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_names.isEmpty)
              const StatusMessage(
                text: "Aylık nöbet tablosunu Excel'den yükleyin veya önce "
                    'eczaneleri kaydedin.',
              )
            else
              for (final DateTime date in _dates)
                _DayRow(
                  date: date,
                  day: days[DateFormatter.isoDate(date)],
                  names: _names,
                ),
          ],
        ),
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.date, required this.day, required this.names});

  final DateTime date;
  final DutyDay? day;
  final Map<String, String> names;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final DutyDay? day = this.day;

    return PanelCard(
      onTap: () => context.go(PanelRoutes.duty(date)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${DateFormatter.long(date)} ${DateFormatter.weekday(date)}',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (day == null)
                  Text(
                    'Nöbet girilmedi',
                    style: textTheme.bodySmall
                        ?.copyWith(color: context.palette.warning),
                  )
                else
                  Text(
                    '${formatTime(day.startsAt)} – ${formatTime(day.endsAt)} · '
                    '${[
                      for (final String id in day.pharmacyIds) names[id] ?? '?',
                    ].join(', ')}',
                    style: textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
