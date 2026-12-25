import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../../app/unsaved_changes_guard.dart';
import 'application_guide_repository.dart';
import 'sections_editor.dart';

/// Rehber ekleme ve düzenleme; başlıklar rehberle birlikte kaydedilir.
/// [itemId] yoksa yeni kayıttır.
class ApplicationGuideFormPage extends StatefulWidget {
  const ApplicationGuideFormPage({super.key, this.itemId});

  final String? itemId;

  @override
  State<ApplicationGuideFormPage> createState() =>
      _ApplicationGuideFormPageState();
}

class _ApplicationGuideFormPageState extends State<ApplicationGuideFormPage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _summary = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _onlineUrl = TextEditingController();
  final TextEditingController _sortOrder = TextEditingController(text: '0');
  List<GuideSection> _sections = const [];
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
    for (final TextEditingController controller in [
      _title,
      _summary,
      _phone,
      _onlineUrl,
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
      final AdminApplicationGuide guide = await context
          .read<ApplicationGuideRepository>()
          .fetch(widget.itemId!);
      if (!mounted) return;
      final ApplicationGuide details = guide.details;
      _title.text = details.title;
      _summary.text = details.summary ?? '';
      _phone.text = details.phone ?? '';
      _onlineUrl.text = details.onlineUrl?.toString() ?? '';
      _sortOrder.text = '${guide.sortOrder}';
      _sections = details.sections;
      _isPublished = guide.isPublished;
    } on ApiException catch (error) {
      _loadError = error.message;
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!_form.currentState!.validate()) {
      showMessage(context, 'İşaretli alanları düzeltin.');
      return;
    }
    if (_isPublished && _sections.isEmpty) {
      setState(
        () => _saveError = 'Yayınlamak için en az bir başlık ekleyin.',
      );
      return;
    }
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      await context.read<ApplicationGuideRepository>().save(
            id: widget.itemId,
            title: _title.text.trim(),
            summary: _summary.text.trim(),
            phone: _phone.text.trim(),
            onlineUrl: _onlineUrl.text.trim(),
            sections: _sections,
            sortOrder: int.parse(_sortOrder.text),
            isPublished: _isPublished,
          );
      if (!mounted) return;
      showMessage(
        context,
        _isPublished ? 'Rehber yayında.' : 'Taslak kaydedildi.',
      );
      context.go(PanelRoutes.applicationGuides);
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

  void _markDirty(String _) {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  static String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Bu alan zorunludur.' : null;

  static String? _optionalUrl(String? value) {
    final String text = (value ?? '').trim();
    final Uri? uri = Uri.tryParse(text);
    return text.isEmpty ||
            (uri != null &&
                uri.host.isNotEmpty &&
                (uri.isScheme('https') || uri.isScheme('http')))
        ? null
        : 'Bağlantı https:// ile başlamalıdır.';
  }

  @override
  Widget build(BuildContext context) {
    return UnsavedChangesGuard(
      isDirty: _isDirty,
      isSaving: _isSaving,
      onLeave: () => context.go(PanelRoutes.applicationGuides),
      child: PanelScaffold(
        title: _isNew ? 'Yeni rehber' : 'Rehberi düzenle',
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
    const Widget gap = SizedBox(height: AppSpacing.md);

    return Form(
      key: _form,
      child: PanelList(
        children: [
          TextFormField(
            controller: _title,
            onChanged: _markDirty,
            maxLength: 150,
            decoration: const InputDecoration(
              labelText: 'Rehber adı',
              hintText: 'Nikah İşlemleri',
            ),
            validator: _required,
          ),
          gap,
          TextFormField(
            controller: _summary,
            onChanged: _markDirty,
            maxLength: 300,
            decoration: const InputDecoration(
              labelText: 'Kısa açıklama (isteğe bağlı)',
              helperText: 'Listede adın altında görünür.',
            ),
          ),
          const Divider(height: AppSpacing.xl * 2),
          Text('Başlıklar', style: Theme.of(context).textTheme.titleMedium),
          gap,
          SectionsEditor(
            sections: _sections,
            onChanged: (value) => _edit(() => _sections = value),
          ),
          const Divider(height: AppSpacing.xl * 2),
          TextFormField(
            controller: _phone,
            onChanged: _markDirty,
            keyboardType: TextInputType.phone,
            maxLength: 20,
            decoration: const InputDecoration(
              labelText: 'Birimin telefonu (isteğe bağlı)',
              helperText: 'Boş bırakılırsa belediye santrali gösterilir.',
            ),
          ),
          gap,
          TextFormField(
            controller: _onlineUrl,
            onChanged: _markDirty,
            keyboardType: TextInputType.url,
            maxLength: 1000,
            decoration: const InputDecoration(
              labelText: 'Online işlem bağlantısı (isteğe bağlı)',
              hintText: 'https://',
              helperText: 'e-Devlet veya belediye portalındaki sayfa.',
              counterText: '',
            ),
            validator: _optionalUrl,
          ),
          gap,
          TextFormField(
            controller: _sortOrder,
            onChanged: _markDirty,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            decoration: const InputDecoration(
              labelText: 'Listedeki sırası',
              helperText: 'Küçük olan önce gelir; eşitlerde ada bakılır.',
            ),
            validator: _required,
          ),
          gap,
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Yayında'),
            subtitle: const Text('Taslaklar vatandaş uygulamasında görünmez.'),
            value: _isPublished,
            onChanged: (value) => _edit(() => _isPublished = value),
          ),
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
}
