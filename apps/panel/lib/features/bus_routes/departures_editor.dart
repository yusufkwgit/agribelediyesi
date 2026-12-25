import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import 'departure_times.dart';

/// Bir yön ve gün türünün kalkış saatleri: yazarak veya aralıkla ekleme.
class DeparturesEditor extends StatefulWidget {
  const DeparturesEditor({
    super.key,
    required this.times,
    required this.onChanged,
  });

  /// Sıralı, tekrarsız `HH:mm` saatleri.
  final List<String> times;
  final ValueChanged<List<String>> onChanged;

  @override
  State<DeparturesEditor> createState() => DeparturesEditorState();
}

class DeparturesEditorState extends State<DeparturesEditor> {
  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Kutuda yazılı kalan saatleri ekler; okunamayan saat varsa `false` döner.
  bool commit() {
    final (:List<String> times, :String? invalid) =
        DepartureTimes.parse(_input.text);
    setState(
      () => _error = invalid == null ? null : '“$invalid” bir saat değil.',
    );
    if (invalid != null) return false;
    _input.clear();
    if (times.isNotEmpty) _merge(times);
    return true;
  }

  void _merge(List<String> times) => widget.onChanged(
        {...widget.times, ...times}.toList()..sort(),
      );

  Future<void> _addRange() async {
    final List<String>? times = await showDialog<List<String>>(
      context: context,
      builder: (_) => const _RangeDialog(),
    );
    if (times != null) _merge(times);
  }

  @override
  Widget build(BuildContext context) {
    final List<String> times = widget.times;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (times.isEmpty)
          Text(
            'Bu gün için sefer yok.',
            style: Theme.of(context).textTheme.bodySmall,
          )
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final String time in times)
                InputChip(
                  label: Text(time),
                  deleteButtonTooltipMessage: '$time seferini kaldır',
                  onDeleted: () => widget.onChanged(
                    [
                      for (final String t in times)
                        if (t != time) t,
                    ],
                  ),
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const ValueKey('new-departures'),
          controller: _input,
          focusNode: _focus,
          onSubmitted: (_) {
            commit();
            _focus.requestFocus();
          },
          decoration: InputDecoration(
            labelText: 'Kalkış saatleri',
            hintText: '06:30, 07:00, 07:30',
            helperText: 'Birden çok saati virgül veya boşlukla ayırın.',
            errorText: _error,
            suffixIcon: IconButton(
              tooltip: 'Saatleri ekle',
              onPressed: commit,
              icon: const Icon(Icons.add),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            OutlinedButton.icon(
              onPressed: _addRange,
              icon: const Icon(Icons.more_time, size: 18),
              label: const Text('Aralıkla ekle'),
            ),
            if (times.isNotEmpty)
              TextButton(
                onPressed: () => widget.onChanged(const []),
                child: const Text('Saatleri temizle'),
              ),
          ],
        ),
      ],
    );
  }
}

class _RangeDialog extends StatefulWidget {
  const _RangeDialog();

  @override
  State<_RangeDialog> createState() => _RangeDialogState();
}

class _RangeDialogState extends State<_RangeDialog> {
  final TextEditingController _first = TextEditingController();
  final TextEditingController _last = TextEditingController();
  final TextEditingController _interval = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _interval.dispose();
    super.dispose();
  }

  void _save() {
    final List<String>? times = DepartureTimes.every(
      int.tryParse(_interval.text.trim()) ?? 0,
      _first.text,
      _last.text,
    );
    if (times == null) {
      setState(
        () => _error = 'Saatleri 06:30 gibi, aralığı dakika olarak yazın. '
            'Son sefer ilk seferden önce olamaz.',
      );
      return;
    }
    Navigator.pop(context, times);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Aralıkla sefer ekle'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (
                    TextEditingController controller,
                    String label,
                    String hint
                  ) in [
                (_first, 'İlk sefer', '06:30'),
                (_last, 'Son sefer', '22:30'),
                (_interval, 'Kaç dakikada bir', '20'),
              ]) ...[
                TextField(
                  controller: controller,
                  onSubmitted: (_) => _save(),
                  decoration: InputDecoration(labelText: label, hintText: hint),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(onPressed: _save, child: const Text('Ekle')),
        ],
      );
}
