import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../../app/unsaved_changes_guard.dart';
import '../content/date_time_field.dart';
import 'obituary_repository.dart';

/// Vefat ilanı ekleme ve düzenleme. [itemId] yoksa yeni kayıttır.
class ObituaryFormPage extends StatefulWidget {
  const ObituaryFormPage({super.key, this.itemId});

  final String? itemId;

  @override
  State<ObituaryFormPage> createState() => _ObituaryFormPageState();
}

class _ObituaryFormPageState extends State<ObituaryFormPage> {
  static const int _maxAge = 130;

  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _fullName = TextEditingController();
  final TextEditingController _age = TextEditingController();
  final TextEditingController _neighborhood = TextEditingController();
  final TextEditingController _mosque = TextEditingController();
  final TextEditingController _cemetery = TextEditingController();
  final TextEditingController _condolenceAddress = TextEditingController();
  DateTime _funeralDate = TurkeyTime.now();
  FuneralStatus? _status;
  bool _isPublished = false;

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
    _fullName.dispose();
    _age.dispose();
    _neighborhood.dispose();
    _mosque.dispose();
    _cemetery.dispose();
    _condolenceAddress.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final AdminObituary item =
          await context.read<ObituaryRepository>().fetch(widget.itemId!);
      if (!mounted) return;
      final Obituary details = item.details;
      _fullName.text = details.fullName;
      _age.text = details.age?.toString() ?? '';
      _neighborhood.text = details.neighborhood;
      _mosque.text = details.mosque;
      _cemetery.text = details.cemetery;
      _condolenceAddress.text = details.condolenceAddress ?? '';
      _funeralDate = details.funeralDate;
      _status = details.status;
      _isPublished = item.isPublished;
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
    final String condolenceAddress = _condolenceAddress.text.trim();
    try {
      await context.read<ObituaryRepository>().save(
            Obituary(
              fullName: _fullName.text.trim(),
              age: int.tryParse(_age.text),
              neighborhood: _neighborhood.text.trim(),
              funeralDate: _funeralDate,
              status: _status,
              mosque: _mosque.text.trim(),
              cemetery: _cemetery.text.trim(),
              condolenceAddress:
                  condolenceAddress.isEmpty ? null : condolenceAddress,
            ),
            isPublished: _isPublished,
            id: widget.itemId,
          );
      if (!mounted) return;
      showMessage(
        context,
        _isPublished ? 'Vefat ilanı kaydedildi.' : 'Taslak kaydedildi.',
      );
      context.go(PanelRoutes.obituaries);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = error.message;
      });
    }
  }

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  static String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Bu alan zorunludur.' : null;

  static String? _validateAge(String? value) =>
      (int.tryParse(value ?? '') ?? 0) > _maxAge
          ? 'Yaş en fazla $_maxAge olabilir.'
          : null;

  Widget _textField(
    TextEditingController controller,
    String label, {
    int maxLength = 150,
    bool isRequired = true,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: TextFormField(
          controller: controller,
          onChanged: (_) => _markDirty(),
          decoration: InputDecoration(
            labelText: isRequired ? label : '$label (isteğe bağlı)',
          ),
          maxLength: maxLength,
          validator: isRequired ? _required : null,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return UnsavedChangesGuard(
      isDirty: _isDirty,
      isSaving: _isSaving,
      onLeave: () => context.go(PanelRoutes.obituaries),
      child: PanelScaffold(
        title: _isNew ? 'Yeni vefat ilanı' : 'Vefat ilanı düzenle',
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
    return Form(
      key: _form,
      child: PanelList(
        children: [
          _textField(_fullName, 'Ad soyad'),
          TextFormField(
            controller: _age,
            onChanged: (_) => _markDirty(),
            decoration: const InputDecoration(
              labelText: 'Yaş (isteğe bağlı)',
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            validator: _validateAge,
          ),
          const SizedBox(height: AppSpacing.lg),
          _textField(_neighborhood, 'Mahalle veya köy'),
          DateTimeField(
            label: 'Cenaze tarihi',
            helperText: 'İlan, cenaze günü dahil 3 gün görünür.',
            value: _funeralDate,
            initialDate: _funeralDate,
            hasTime: false,
            onChanged: (value) => setState(() {
              _funeralDate = value;
              _isDirty = true;
            }),
          ),
          const SizedBox(height: AppSpacing.lg),
          DropdownButtonFormField<FuneralStatus>(
            value: _status,
            decoration: const InputDecoration(labelText: 'Cenaze vakti'),
            items: [
              for (final FuneralStatus status in FuneralStatus.values)
                DropdownMenuItem(value: status, child: Text(status.label)),
            ],
            onChanged: (value) {
              _status = value;
              _markDirty();
            },
            validator: (value) => value == null ? 'Bir vakit seçin.' : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          _textField(_mosque, 'Cami'),
          _textField(_cemetery, 'Mezarlık'),
          _textField(
            _condolenceAddress,
            'Taziye adresi',
            maxLength: 300,
            isRequired: false,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Yayında'),
            subtitle: Text(
              _isPublished
                  ? 'Vatandaş uygulamasında görünür. Ailenin onayı olduğundan '
                      'emin olun.'
                  : 'Taslak olarak kalır, vatandaşlar göremez.',
            ),
            value: _isPublished,
            onChanged: (value) => setState(() {
              _isPublished = value;
              _isDirty = true;
            }),
          ),
          if (_saveError != null) ...[
            const SizedBox(height: AppSpacing.sm),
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
}
