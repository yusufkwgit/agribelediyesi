import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../../app/unsaved_changes_guard.dart';
import 'bus_route_repository.dart';
import 'departures_editor.dart';
import 'stops_editor.dart';

/// Hat ekleme ve düzenleme; duraklar ve saatler hatla birlikte kaydedilir.
/// [itemId] yoksa yeni kayıttır.
class BusRouteFormPage extends StatefulWidget {
  const BusRouteFormPage({super.key, this.itemId});

  final String? itemId;

  @override
  State<BusRouteFormPage> createState() => _BusRouteFormPageState();
}

class _BusRouteFormPageState extends State<BusRouteFormPage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final GlobalKey<StopsEditorState> _stopsEditor = GlobalKey();
  final GlobalKey<DeparturesEditorState> _departuresEditor = GlobalKey();
  final TextEditingController _code = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _start = TextEditingController();
  final TextEditingController _end = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _sortOrder = TextEditingController(text: '0');

  final Map<BusDirection, List<BusStop>> _stops = {};
  final Map<BusScheduleKey, List<String>> _schedules = {};
  bool _isActive = true;

  /// Duraklar ve saatler bu yön için düzenlenir.
  BusDirection _direction = BusDirection.gidis;
  DayType _day = DayType.haftaIci;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isDirty = false;
  String? _loadError;
  String? _saveError;

  bool get _isNew => widget.itemId == null;

  @override
  void initState() {
    super.initState();
    if (!_isNew) _load();
  }

  @override
  void dispose() {
    for (final TextEditingController controller in [
      _code,
      _name,
      _start,
      _end,
      _description,
      _sortOrder,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final AdminBusRoute route =
          await context.read<BusRouteRepository>().fetch(widget.itemId!);
      if (!mounted) return;
      final BusRoute details = route.details;
      _code.text = details.code;
      _name.text = details.name;
      _start.text = details.startPoint;
      _end.text = details.endPoint;
      _description.text = details.description ?? '';
      _sortOrder.text = '${route.sortOrder}';
      _isActive = route.isActive;
      for (final BusDirection direction in BusDirection.values) {
        _stops[direction] = details.stopsOf(direction);
      }
      _schedules.addAll(details.schedules);
    } on ApiException catch (error) {
      _loadError = error.message;
    }
    if (mounted) setState(() => _isLoading = false);
  }

  /// Kutulara yazılıp eklenmemiş durak ve saatleri listeye alır.
  bool _commitPending() {
    _stopsEditor.currentState?.commit();
    return _departuresEditor.currentState?.commit() ?? true;
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!_form.currentState!.validate() || !_commitPending()) {
      showMessage(context, 'İşaretli alanları düzeltin.');
      return;
    }
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      await context.read<BusRouteRepository>().save(
        (
          details: BusRoute(
            code: _code.text.trim(),
            name: _name.text.trim(),
            startPoint: _start.text.trim(),
            endPoint: _end.text.trim(),
            description: _description.text.trim(),
            stops: [
              for (final BusDirection direction in BusDirection.values)
                ...?_stops[direction],
            ],
            schedules: _schedules,
          ),
          isActive: _isActive,
          sortOrder: int.parse(_sortOrder.text),
        ),
        id: widget.itemId,
      );
      if (!mounted) return;
      showMessage(context, 'Hat kaydedildi.');
      context.go(PanelRoutes.busRoutes);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = error.message;
      });
    }
  }

  void _edit(VoidCallback change) => setState(() {
        change();
        _isDirty = true;
      });

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  /// Yazılı kalan saat okunamıyorsa kaybolmaması için geçiş yapılmaz.
  void _switchTo({BusDirection? direction, DayType? day}) {
    if (!_commitPending()) return;
    setState(() {
      _direction = direction ?? _direction;
      _day = day ?? _day;
    });
  }

  static String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Bu alan zorunludur.' : null;

  @override
  Widget build(BuildContext context) {
    return UnsavedChangesGuard(
      isDirty: _isDirty,
      isSaving: _isSaving,
      onLeave: () => context.go(PanelRoutes.busRoutes),
      child: PanelScaffold(
        title: _isNew ? 'Yeni hat' : 'Hat düzenle',
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? PanelList(
                    children: [
                      StatusMessage(text: _loadError!, onRetry: _load),
                    ],
                  )
                : _buildForm(context),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int maxLength = 150,
    String? helper,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: TextFormField(
          controller: controller,
          onChanged: (_) => _markDirty(),
          maxLength: maxLength,
          decoration: InputDecoration(labelText: label, helperText: helper),
          validator: _required,
        ),
      );

  Widget _buildForm(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    const Widget gap = SizedBox(height: AppSpacing.md);

    return Form(
      key: _form,
      child: PanelList(
        children: [
          _field(
            _code,
            'Hat numarası',
            maxLength: 20,
            helper: 'Araçta yazan numara, örneğin A1.',
          ),
          _field(_name, 'Hat adı'),
          _field(_start, 'Başlangıç'),
          _field(_end, 'Bitiş'),
          TextFormField(
            controller: _description,
            onChanged: (_) => _markDirty(),
            decoration: const InputDecoration(
              labelText: 'Açıklama (isteğe bağlı)',
              alignLabelWithHint: true,
              contentPadding: EdgeInsets.all(AppSpacing.lg),
            ),
            minLines: 2,
            maxLines: 5,
            maxLength: 1000,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _sortOrder,
            onChanged: (_) => _markDirty(),
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            decoration: const InputDecoration(
              labelText: 'Listedeki sırası',
              helperText: 'Küçük olan önce gelir; eşitlerde hat numarasına '
                  'bakılır.',
            ),
            validator: _required,
          ),
          gap,
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Hat aktif'),
            subtitle: const Text('Pasif hat vatandaş uygulamasında görünmez.'),
            value: _isActive,
            onChanged: (value) => _edit(() => _isActive = value),
          ),
          const Divider(height: AppSpacing.xl * 2),
          SegmentedButton<BusDirection>(
            segments: [
              for (final BusDirection direction in BusDirection.values)
                ButtonSegment(value: direction, label: Text(direction.label)),
            ],
            selected: {_direction},
            showSelectedIcon: false,
            onSelectionChanged: (value) => _switchTo(direction: value.single),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('${_direction.label} durakları', style: textTheme.titleMedium),
          gap,
          ..._buildStops(),
          const SizedBox(height: AppSpacing.xl),
          Text(
            '${_direction.label} kalkış saatleri',
            style: textTheme.titleMedium,
          ),
          gap,
          ..._buildDepartures(),
          if (_saveError != null) ...[
            gap,
            Text(
              _saveError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _isSaving ? null : _save,
              child: Text(_isSaving ? 'Kaydediliyor…' : 'Kaydet'),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildStops() {
    final BusDirection direction = _direction;
    final BusDirection other = direction == BusDirection.gidis
        ? BusDirection.donus
        : BusDirection.gidis;
    final List<BusStop> stops = _stops[direction] ?? const [];
    final List<BusStop> otherStops = _stops[other] ?? const [];

    return [
      StopsEditor(
        key: _stopsEditor,
        direction: direction,
        stops: stops,
        onChanged: (value) => _edit(() => _stops[direction] = value),
      ),
      if (stops.isEmpty && otherStops.isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _edit(
              () => _stops[direction] = [
                for (final BusStop stop in otherStops.reversed)
                  BusStop(
                    name: stop.name,
                    direction: direction,
                    latitude: stop.latitude,
                    longitude: stop.longitude,
                  ),
              ],
            ),
            icon: const Icon(Icons.swap_vert, size: 18),
            label: Text('${other.label} duraklarını ters sırayla kopyala'),
          ),
        ),
    ];
  }

  List<Widget> _buildDepartures() {
    final BusScheduleKey key = (_direction, _day);
    final List<String> times = _schedules[key] ?? const [];

    return [
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final DayType day in DayType.values)
            ChoiceChip(
              label: Text(
                '${day.label} (${_schedules[(_direction, day)]?.length ?? 0})',
              ),
              selected: day == _day,
              onSelected: (_) => _switchTo(day: day),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      DeparturesEditor(
        key: _departuresEditor,
        times: times,
        onChanged: (value) => _edit(() => _schedules[key] = value),
      ),
      if (times.isEmpty)
        Wrap(
          children: [
            for (final DayType day in DayType.values)
              if (_schedules[(_direction, day)] case final List<String> source
                  when source.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _edit(() => _schedules[key] = [...source]),
                  icon: const Icon(Icons.copy, size: 18),
                  label: Text('${day.label} saatlerini kopyala'),
                ),
          ],
        ),
    ];
  }
}
