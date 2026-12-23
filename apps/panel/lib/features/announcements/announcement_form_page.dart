import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import 'admin_announcement.dart';
import 'admin_announcement_repository.dart';

/// Duyuru ekleme ve düzenleme. [announcementId] yoksa yeni kayıttır.
class AnnouncementFormPage extends StatefulWidget {
  const AnnouncementFormPage({super.key, this.announcementId});

  final String? announcementId;

  @override
  State<AnnouncementFormPage> createState() => _AnnouncementFormPageState();
}

class _AnnouncementFormPageState extends State<AnnouncementFormPage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _summary = TextEditingController();
  final TextEditingController _content = TextEditingController();
  AnnouncementCategory? _category;
  bool _isPublished = false;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isDirty = false;
  String? _loadError;
  String? _saveError;

  bool get _isNew => widget.announcementId == null;

  @override
  void initState() {
    super.initState();
    if (!_isNew) _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _summary.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final AdminAnnouncement item = await context
          .read<AdminAnnouncementRepository>()
          .fetch(widget.announcementId!);
      if (!mounted) return;
      _title.text = item.title;
      _summary.text = item.summary;
      _content.text = item.content;
      _category = item.category;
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
    try {
      await context.read<AdminAnnouncementRepository>().save(
        (
          title: _title.text.trim(),
          summary: _summary.text.trim(),
          content: _content.text.trim(),
          category: _category!,
          isPublished: _isPublished,
        ),
        id: widget.announcementId,
      );
      if (!mounted) return;
      showMessage(
        context,
        _isPublished ? 'Duyuru yayında.' : 'Taslak kaydedildi.',
      );
      context.go('/duyurular');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = error.message;
      });
    }
  }

  Future<void> _confirmLeave() async {
    final bool? leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Değişiklikler kaydedilmedi'),
        content: const Text('Çıkarsanız yaptığınız değişiklikler kaybolur.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kaydetmeden çık'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Düzenlemeye dön'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) context.go('/duyurular');
  }

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  static String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Bu alan zorunludur.' : null;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isSaving) _confirmLeave();
      },
      child: PanelScaffold(
        title: _isNew ? 'Yeni duyuru' : 'Duyuruyu düzenle',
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
            controller: _title,
            onChanged: (_) => _markDirty(),
            decoration: const InputDecoration(labelText: 'Başlık'),
            maxLength: 200,
            validator: _required,
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<AnnouncementCategory>(
            value: _category,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: [
              for (final AnnouncementCategory category
                  in AnnouncementCategory.values)
                DropdownMenuItem(value: category, child: Text(category.label)),
            ],
            onChanged: (value) {
              _category = value;
              _markDirty();
            },
            validator: (value) =>
                value == null ? 'Bir kategori seçin.' : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: _summary,
            onChanged: (_) => _markDirty(),
            decoration: const InputDecoration(
              labelText: 'Özet',
              helperText: 'Duyuru listesinde görünür.',
              alignLabelWithHint: true,
              contentPadding: EdgeInsets.all(AppSpacing.lg),
            ),
            minLines: 2,
            maxLines: 4,
            maxLength: 500,
            validator: _required,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _content,
            onChanged: (_) => _markDirty(),
            decoration: const InputDecoration(
              labelText: 'Tam metin (isteğe bağlı)',
              alignLabelWithHint: true,
              contentPadding: EdgeInsets.all(AppSpacing.lg),
            ),
            minLines: 8,
            maxLines: 20,
            maxLength: 20000,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Yayında'),
            subtitle: Text(
              _isPublished
                  ? 'Kaydedince vatandaş uygulamasında görünür.'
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
