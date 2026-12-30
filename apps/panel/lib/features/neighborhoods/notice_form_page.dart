import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../../app/unsaved_changes_guard.dart';
import '../content/date_time_field.dart';
import 'neighborhood_repository.dart';

/// Su kesintisi veya kış uyarısı ekleme ve düzenleme. [itemId] yoksa yeni kayıttır.
class NoticeFormPage extends StatefulWidget {
  const NoticeFormPage({super.key, this.itemId});

  final String? itemId;

  @override
  State<NoticeFormPage> createState() => _NoticeFormPageState();
}

class _NoticeFormPageState extends State<NoticeFormPage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _message = TextEditingController();
  NoticeKind _kind = NoticeKind.waterCut;
  bool _isCityWide = false;
  final Set<String> _selected = {};
  DateTime _startsAt = TurkeyTime.now();
  DateTime? _endsAt;

  List<String> _neighborhoods = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isDirty = false;
  String? _loadError;
  String? _saveError;

  bool get _isNew => widget.itemId == null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    final NeighborhoodRepository repository =
        context.read<NeighborhoodRepository>();
    try {
      final List<AdminRoad> roads = await repository.fetchRoads();
      _neighborhoods = [for (final AdminRoad road in roads) road.neighborhood];
      if (widget.itemId case final String id) {
        final NeighborhoodNotice item = await repository.fetchNotice(id);
        if (!mounted) return;
        _kind = item.kind ?? _kind;
        _message.text = item.message;
        _isCityWide = item.isCityWide;
        _selected
          ..clear()
          ..addAll(item.neighborhoods);
        _startsAt = item.startsAt;
        _endsAt = item.endsAt;
      }
    } on ApiException catch (error) {
      _loadError = error.message;
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _save() async {
    if (_isSaving || !_form.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      await context.read<NeighborhoodRepository>().saveNotice(
            id: widget.itemId,
            kind: _kind,
            message: _message.text.trim(),
            isCityWide: _isCityWide,
            neighborhoods: _selected,
            startsAt: _startsAt,
            endsAt: _endsAt!,
          );
      if (!mounted) return;
      showMessage(context, '${_kind.label} yayınlandı.');
      context.go(PanelRoutes.neighborhoods);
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

  @override
  Widget build(BuildContext context) {
    return UnsavedChangesGuard(
      isDirty: _isDirty,
      isSaving: _isSaving,
      child: PanelScaffold(
        title: _isNew ? 'Yeni kesinti / uyarı' : 'Kesinti / uyarı düzenle',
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

  Widget _buildForm(BuildContext context) {
    final bool isWaterCut = _kind == NoticeKind.waterCut;
    final Color errorColor = Theme.of(context).colorScheme.error;

    return Form(
      key: _form,
      child: PanelList(
        children: [
          SegmentedButton<NoticeKind>(
            segments: [
              for (final NoticeKind kind in NoticeKind.values)
                ButtonSegment(value: kind, label: Text(kind.label)),
            ],
            selected: {_kind},
            onSelectionChanged: (value) => _edit(() => _kind = value.first),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: _message,
            onChanged: (_) => _edit(() {}),
            decoration: InputDecoration(
              labelText: 'Açıklama',
              hintText: isWaterCut
                  ? 'Örnek: Ana hat arızası nedeniyle su verilemiyor.'
                  : 'Örnek: Don bekleniyor, su sayacınızı koruyun.',
            ),
            maxLength: 300,
            minLines: 2,
            maxLines: 5,
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Bu alan zorunludur.' : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          DateTimeField(
            label: 'Başlangıç',
            value: _startsAt,
            initialDate: _startsAt,
            onChanged: (value) => _edit(() => _startsAt = value),
          ),
          const SizedBox(height: AppSpacing.lg),
          DateTimeField(
            label: isWaterCut ? 'Tahmini bitiş' : 'Bitiş',
            helperText: isWaterCut
                ? 'Kesinti, bu saatten 6 saat sonra kendiliğinden kalkar. '
                    'Su gelince kaydı silin, uzarsa saati güncelleyin.'
                : 'Uyarı bu saatte kendiliğinden kalkar.',
            value: _endsAt,
            initialDate: _startsAt.add(Duration(hours: isWaterCut ? 4 : 24)),
            onChanged: (value) => _edit(() => _endsAt = value),
            validator: () => switch (_endsAt) {
              null => 'Bitiş zamanını seçin.',
              final DateTime end when !end.isAfter(_startsAt) =>
                'Bitiş, başlangıçtan sonra olmalıdır.',
              _ => null,
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Bütün şehir'),
            value: _isCityWide,
            onChanged: (value) => _edit(() => _isCityWide = value),
          ),
          if (!_isCityWide)
            FormField<void>(
              validator: (_) =>
                  _selected.isEmpty ? 'En az bir mahalle seçin.' : null,
              builder: (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final String name in _neighborhoods)
                        FilterChip(
                          label: Text(name),
                          selected: _selected.contains(name),
                          onSelected: (value) => _edit(
                            () => value
                                ? _selected.add(name)
                                : _selected.remove(name),
                          ),
                        ),
                    ],
                  ),
                  if (field.errorText case final String error)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Text(error, style: TextStyle(color: errorColor)),
                    ),
                ],
              ),
            ),
          if (_saveError != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(_saveError!, style: TextStyle(color: errorColor)),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Kaydedince vatandaş uygulamasında hemen görünür.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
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
}
