import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

/// Bir yönün durakları: ekleme, sürükleyerek sıralama, düzenleme ve silme.
class StopsEditor extends StatefulWidget {
  const StopsEditor({
    super.key,
    required this.direction,
    required this.stops,
    required this.onChanged,
  });

  final BusDirection direction;
  final List<BusStop> stops;
  final ValueChanged<List<BusStop>> onChanged;

  @override
  State<StopsEditor> createState() => StopsEditorState();
}

class StopsEditorState extends State<StopsEditor> {
  final TextEditingController _name = TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _name.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Kutuda yazılı kalan durağı ekler.
  void commit() {
    final String name = _name.text.trim();
    if (name.isEmpty) return;
    _name.clear();
    widget.onChanged([
      ...widget.stops,
      BusStop(name: name, direction: widget.direction),
    ]);
  }

  void _add() {
    commit();
    // Duraklar art arda yazılabilsin.
    _focus.requestFocus();
  }

  void _reorder(int from, int to) {
    final List<BusStop> stops = [...widget.stops];
    final BusStop stop = stops.removeAt(from);
    stops.insert(to > from ? to - 1 : to, stop);
    widget.onChanged(stops);
  }

  Future<void> _edit(int index) async {
    final BusStop? stop = await showDialog<BusStop>(
      context: context,
      builder: (_) => _StopDialog(stop: widget.stops[index]),
    );
    if (stop != null) widget.onChanged([...widget.stops]..[index] = stop);
  }

  @override
  Widget build(BuildContext context) {
    final List<BusStop> stops = widget.stops;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (stops.isEmpty)
          Text(
            'Bu yönde durak yok. Kalkıştan varışa doğru ekleyin.',
            style: Theme.of(context).textTheme.bodySmall,
          )
        else
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorder: _reorder,
            children: [
              for (final (int index, BusStop stop) in stops.indexed)
                ListTile(
                  key: ObjectKey(stop),
                  contentPadding: EdgeInsets.zero,
                  leading: ReorderableDragStartListener(
                    index: index,
                    child: const Tooltip(
                      message: 'Sürükleyerek sırala',
                      child: Icon(Icons.drag_handle),
                    ),
                  ),
                  title: Text('${index + 1}. ${stop.name}'),
                  subtitle:
                      stop.coordinates == null ? null : Text(stop.coordinates!),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Durağı düzenle',
                        onPressed: () => _edit(index),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Durağı kaldır',
                        onPressed: () =>
                            widget.onChanged([...stops]..removeAt(index)),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          key: const ValueKey('new-stop'),
          controller: _name,
          focusNode: _focus,
          maxLength: 150,
          onSubmitted: (_) => _add(),
          decoration: InputDecoration(
            labelText: 'Yeni durak',
            helperText: 'Yazıp Enter’a basın.',
            counterText: '',
            suffixIcon: IconButton(
              tooltip: 'Durak ekle',
              onPressed: _add,
              icon: const Icon(Icons.add),
            ),
          ),
        ),
      ],
    );
  }
}

class _StopDialog extends StatefulWidget {
  const _StopDialog({required this.stop});

  final BusStop stop;

  @override
  State<_StopDialog> createState() => _StopDialogState();
}

class _StopDialogState extends State<_StopDialog> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: widget.stop.name);
  late final TextEditingController _location =
      TextEditingController(text: widget.stop.coordinates);

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    super.dispose();
  }

  /// `39.72, 43.05` biçimini okur; geçersizse `null`.
  static (double, double)? _parse(String text) {
    final List<double?> parts = [
      for (final String part in text.split(',')) double.tryParse(part.trim()),
    ];
    return switch (parts) {
      [final double latitude, final double longitude]
          when latitude.abs() <= 90 && longitude.abs() <= 180 =>
        (latitude, longitude),
      _ => null,
    };
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final (double, double)? location = _parse(_location.text);
    Navigator.pop(
      context,
      BusStop(
        name: _name.text.trim(),
        direction: widget.stop.direction,
        latitude: location?.$1,
        longitude: location?.$2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Durağı düzenle'),
        content: Form(
          key: _form,
          child: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  maxLength: 150,
                  decoration: const InputDecoration(labelText: 'Durak adı'),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Bu alan zorunludur.'
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _location,
                  decoration: const InputDecoration(
                    labelText: 'Konum (isteğe bağlı)',
                    hintText: '39.7191, 43.0503',
                    helperText: 'Google Haritalar’da noktaya sağ tıklayıp '
                        'kopyaladığınız enlem ve boylam.',
                    helperMaxLines: 2,
                  ),
                  validator: (value) =>
                      (value ?? '').trim().isEmpty || _parse(value!) != null
                          ? null
                          : 'Enlem ve boylamı virgülle ayırarak yazın.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(onPressed: _save, child: const Text('Tamam')),
        ],
      );
}
