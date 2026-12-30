import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import 'neighborhood_repository.dart';

/// Mahalleleri seçip yol durumlarını birlikte değiştirir.
class RoadStatusEditor extends StatefulWidget {
  const RoadStatusEditor({super.key, required this.roads});

  final List<AdminRoad> roads;

  @override
  State<RoadStatusEditor> createState() => _RoadStatusEditorState();
}

class _RoadStatusEditorState extends State<RoadStatusEditor> {
  final TextEditingController _note = TextEditingController();
  final Set<String> _selected = {};
  bool _isSaving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(RoadState? state) async {
    setState(() => _isSaving = true);
    final String note = _note.text.trim();
    final int count = _selected.length;
    String message;
    try {
      await context.read<NeighborhoodRepository>().saveRoads(
            _selected,
            state: state,
            note: state == null || note.isEmpty ? null : note,
          );
      _selected.clear();
      _note.clear();
      message = state == null
          ? '$count mahallenin durumu kaldırıldı.'
          : '$count mahalle “${state.label}” olarak kaydedildi.';
    } on ApiException catch (error) {
      message = error.message;
    }
    if (!mounted) return;
    setState(() => _isSaving = false);
    showMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final bool canSave = _selected.isNotEmpty && !_isSaving;
    final bool isAllSelected = _selected.length == widget.roads.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Mahalleleri işaretleyin, sonra durumu seçin. Yenilenmeyen durum '
          '12 saat sonra vatandaş uygulamasından kendiliğinden kalkar.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _note,
          maxLength: 200,
          decoration: const InputDecoration(
            labelText: 'Not (isteğe bağlı)',
            hintText: 'Örnek: Ara sokaklarda buzlanma var.',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final RoadState state in RoadState.values)
              FilledButton.tonalIcon(
                onPressed: canSave ? () => _save(state) : null,
                icon: Icon(_icon(state)),
                label: Text(state.label),
              ),
            TextButton(
              onPressed: canSave ? () => _save(null) : null,
              child: const Text('Durumu kaldır'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        CheckboxListTile(
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          tristate: true,
          value: isAllSelected
              ? true
              : _selected.isEmpty
                  ? false
                  : null,
          title: Text(
            _selected.isEmpty
                ? 'Tümünü seç'
                : '${_selected.length} mahalle seçildi',
          ),
          onChanged: (_) => setState(() {
            if (isAllSelected) {
              _selected.clear();
            } else {
              _selected.addAll(widget.roads.map((road) => road.neighborhood));
            }
          }),
        ),
        const Divider(),
        for (final AdminRoad road in widget.roads)
          CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            value: _selected.contains(road.neighborhood),
            title: Text(road.neighborhood),
            subtitle: _RoadSummary(road: road),
            onChanged: (value) => setState(
              () => value!
                  ? _selected.add(road.neighborhood)
                  : _selected.remove(road.neighborhood),
            ),
          ),
      ],
    );
  }

  static IconData _icon(RoadState state) => switch (state) {
        RoadState.closed => Icons.block,
        RoadState.working => Icons.engineering_outlined,
        RoadState.open => Icons.check_circle_outline,
      };
}

class _RoadSummary extends StatelessWidget {
  const _RoadSummary({required this.road});

  final AdminRoad road;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextStyle? style = Theme.of(context).textTheme.bodySmall;
    final RoadStatus? status = road.road;
    if (status == null) return Text('Durum girilmemiş', style: style);

    final Color color = road.isExpired
        ? palette.textSecondary
        : switch (status.state) {
            RoadState.closed => palette.error,
            RoadState.working => palette.warning,
            RoadState.open => palette.success,
            null => palette.textSecondary,
          };
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(
            text: '${status.state?.label ?? 'Bilinmeyen durum'}'
                '${road.isExpired ? ' (süresi doldu)' : ''}',
            style: TextStyle(color: color),
          ),
          TextSpan(text: ' · ${DateFormatter.dateTime(status.updatedAt)}'),
          if (status.note case final String note) TextSpan(text: ' · $note'),
        ],
      ),
    );
  }
}
