import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../../app/unsaved_changes_guard.dart';
import '../content/date_time_field.dart';
import 'pharmacy_repository.dart';

/// Bir günün nöbetçilerini ve saatlerini seçtirir.
class DutyFormPage extends StatefulWidget {
  const DutyFormPage({super.key, required this.date});

  /// Adresteki tarih geçersizse `null`.
  final DateTime? date;

  @override
  State<DutyFormPage> createState() => _DutyFormPageState();
}

class _DutyFormPageState extends State<DutyFormPage> {
  List<AdminPharmacy> _pharmacies = const [];
  Set<String> _selected = {};

  /// Pazar günü eczaneler kapalı olduğundan nöbet sabah başlar.
  late TimeOfDay _startsAt = TimeOfDay(
    hour: widget.date?.weekday == DateTime.sunday ? 8 : 18,
    minute: 0,
  );
  TimeOfDay _endsAt = const TimeOfDay(hour: 8, minute: 0);

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isDirty = false;
  String? _loadError;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final DateTime? date = widget.date;
    if (date == null) {
      _isLoading = false;
      _loadError = 'Geçersiz tarih.';
      return;
    }
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    final PharmacyRepository repository = context.read<PharmacyRepository>();
    try {
      final (List<AdminPharmacy> pharmacies, List<DutyDay> days) = await (
        repository.fetchAll(),
        repository.fetchDays(date, date),
      ).wait;
      if (!mounted) return;
      _pharmacies = pharmacies;
      if (days.isNotEmpty) {
        _startsAt = days.single.startsAt;
        _endsAt = days.single.endsAt;
        _selected = {...days.single.pharmacyIds};
      }
    } on ParallelWaitError<Object?, Object?> {
      _loadError = 'Nöbet yüklenemedi.';
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _save({required bool goToNextDay}) async {
    if (_isSaving) return;
    if (_minutes(_endsAt) > _minutes(_startsAt)) {
      setState(
        () => _saveError = 'Nöbet ertesi sabah biter; bitiş saati başlangıçtan '
            'geç olamaz.',
      );
      return;
    }
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    final DateTime date = widget.date!;
    try {
      await context.read<PharmacyRepository>().saveDay(
        (
          date: date,
          startsAt: _startsAt,
          endsAt: _endsAt,
          pharmacyIds: _selected,
        ),
      );
      if (!mounted) return;
      showMessage(
        context,
        '${DateFormatter.long(date)} nöbeti '
        '${_selected.isEmpty ? 'boş bırakıldı' : 'kaydedildi'}.',
      );
      context.go(
        goToNextDay
            ? PanelRoutes.duty(
                DateTime.utc(date.year, date.month, date.day + 1))
            : PanelRoutes.duties,
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = error.message;
      });
    }
  }

  static int _minutes(TimeOfDay time) => time.hour * 60 + time.minute;

  void _toggle(String id, bool isSelected) => setState(() {
        isSelected ? _selected.add(id) : _selected.remove(id);
        _isDirty = true;
      });

  Widget _timeField(
    String label,
    TimeOfDay value,
    ValueChanged<TimeOfDay> onChanged,
  ) =>
      Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () async {
            final TimeOfDay? time = await pickTime(context, value);
            if (time == null || !mounted) return;
            setState(() {
              onChanged(time);
              _isDirty = true;
            });
          },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              suffixIcon: const Icon(Icons.schedule),
            ),
            child: Text(formatTime(value)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final DateTime? date = widget.date;

    return UnsavedChangesGuard(
      isDirty: _isDirty,
      isSaving: _isSaving,
      onLeave: () => context.go(PanelRoutes.duties),
      child: PanelScaffold(
        title: date == null
            ? 'Nöbet'
            : '${DateFormatter.long(date)} ${DateFormatter.weekday(date)}',
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? PanelList(
                    children: [
                      StatusMessage(
                        text: _loadError!,
                        onRetry: date == null ? null : _load,
                      ),
                    ],
                  )
                : _buildForm(context),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return PanelList(
      children: [
        Row(
          children: [
            _timeField('Başlangıç', _startsAt, (value) => _startsAt = value),
            const SizedBox(width: AppSpacing.md),
            _timeField('Bitiş (ertesi gün)', _endsAt, (v) => _endsAt = v),
          ],
        ),
        for (final District district in District.values)
          if (_pharmacies.any((p) => p.details.district == district)) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(district.label, style: textTheme.titleMedium),
            for (final AdminPharmacy item in _pharmacies)
              if (item.details.district == district)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(item.details.name),
                  subtitle: Text(item.details.address),
                  value: _selected.contains(item.id),
                  onChanged: (value) => _toggle(item.id, value ?? false),
                ),
          ],
        if (_saveError != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _saveError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton(
              onPressed: _isSaving ? null : () => _save(goToNextDay: false),
              child: const Text('Kaydet'),
            ),
            FilledButton(
              onPressed: _isSaving ? null : () => _save(goToNextDay: true),
              child: const Text('Kaydet ve sonraki güne geç'),
            ),
          ],
        ),
      ],
    );
  }
}
