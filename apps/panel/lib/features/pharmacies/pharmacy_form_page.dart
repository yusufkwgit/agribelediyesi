import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../../app/unsaved_changes_guard.dart';
import 'pharmacy_repository.dart';

/// Eczane ekleme ve düzenleme. [itemId] yoksa yeni kayıttır.
class PharmacyFormPage extends StatefulWidget {
  const PharmacyFormPage({super.key, this.itemId});

  final String? itemId;

  @override
  State<PharmacyFormPage> createState() => _PharmacyFormPageState();
}

class _PharmacyFormPageState extends State<PharmacyFormPage> {
  /// Sunucudaki kuralla aynıdır.
  static final RegExp _phonePattern = RegExp(r'^\+?[0-9 ()\-]{7,20}$');

  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _address = TextEditingController();
  District? _district;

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
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final Pharmacy details =
          (await context.read<PharmacyRepository>().fetch(widget.itemId!))
              .details;
      if (!mounted) return;
      _name.text = details.name;
      _phone.text = details.phone;
      _address.text = details.address;
      _district = details.district;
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
      await context.read<PharmacyRepository>().save(
            Pharmacy(
              name: _name.text.trim(),
              phone: _phone.text.trim(),
              address: _address.text.trim(),
              district: _district!,
            ),
            id: widget.itemId,
          );
      if (!mounted) return;
      showMessage(context, 'Eczane kaydedildi.');
      context.go(PanelRoutes.pharmacies);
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

  static String? _validatePhone(String? value) =>
      _phonePattern.hasMatch((value ?? '').trim())
          ? null
          : 'Geçerli bir telefon numarası girin.';

  @override
  Widget build(BuildContext context) {
    return UnsavedChangesGuard(
      isDirty: _isDirty,
      isSaving: _isSaving,
      onLeave: () => context.go(PanelRoutes.pharmacies),
      child: PanelScaffold(
        title: _isNew ? 'Yeni eczane' : 'Eczane düzenle',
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
          TextFormField(
            controller: _name,
            onChanged: (_) => _markDirty(),
            decoration: const InputDecoration(labelText: 'Eczane adı'),
            maxLength: 150,
            validator: _required,
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<District>(
            value: _district,
            decoration: const InputDecoration(labelText: 'İlçe'),
            items: [
              for (final District district in District.values)
                DropdownMenuItem(value: district, child: Text(district.label)),
            ],
            onChanged: (value) {
              _district = value;
              _markDirty();
            },
            validator: (value) => value == null ? 'Bir ilçe seçin.' : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: _phone,
            onChanged: (_) => _markDirty(),
            decoration: const InputDecoration(
              labelText: 'Telefon',
              helperText: 'Vatandaş uygulamadan bu numarayı arar.',
            ),
            keyboardType: TextInputType.phone,
            validator: _validatePhone,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: _address,
            onChanged: (_) => _markDirty(),
            decoration: const InputDecoration(
              labelText: 'Adres',
              helperText: 'Yol tarifi bu adrese göre açılır.',
            ),
            maxLength: 300,
            validator: _required,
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
