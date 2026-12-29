import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../../app/unsaved_changes_guard.dart';
import '../content/admin_content.dart';
import '../content/content_repository.dart';
import '../content/content_type.dart';
import 'notification_repository.dart';

/// Bildirime dokununca açılacak yer.
enum _TargetChoice {
  none('Yok'),
  news('Haber', NotificationTarget.news, ContentType.news),
  announcement(
    'Duyuru',
    NotificationTarget.announcement,
    ContentType.announcements,
  ),
  tender('İhale', NotificationTarget.tender, ContentType.tenders),
  link('Web adresi', NotificationTarget.link);

  const _TargetChoice(this.label, [this.target, this.contentType]);

  final String label;
  final NotificationTarget? target;

  /// Seçilecek içeriğin türü; içerik seçilmiyorsa `null`.
  final ContentType? contentType;
}

/// Herkese elle bildirim gönderme.
class NotificationFormPage extends StatefulWidget {
  const NotificationFormPage({super.key});

  @override
  State<NotificationFormPage> createState() => _NotificationFormPageState();
}

class _NotificationFormPageState extends State<NotificationFormPage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _message = TextEditingController();
  final TextEditingController _url = TextEditingController();
  NotificationCategory? _category;
  _TargetChoice _target = _TargetChoice.none;
  String? _targetId;

  /// Seçilen türün yayındaki içerikleri; yüklenene kadar `null`.
  List<AdminContent>? _contents;
  String? _contentError;

  bool _isSending = false;
  bool _isDirty = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    _url.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  void _selectTarget(_TargetChoice target) {
    setState(() {
      _target = target;
      _targetId = null;
      _isDirty = true;
    });
    _loadContents();
  }

  Future<void> _loadContents() async {
    final _TargetChoice target = _target;
    setState(() {
      _contents = null;
      _contentError = null;
    });
    if (target.contentType == null) return;
    try {
      final List<AdminContent> items =
          await context.read<ContentRepository>().fetchAll(target.contentType!);
      // Bu sırada başka bir tür seçilmiş olabilir.
      if (!mounted || _target != target) return;
      setState(
        () => _contents = [
          for (final AdminContent item in items)
            if (item.isPublished) item,
        ],
      );
    } on ApiException catch (error) {
      if (!mounted || _target != target) return;
      setState(() => _contentError = error.message);
    }
  }

  Future<void> _send() async {
    if (_isSending || !_form.currentState!.validate()) return;
    if (!await _confirm() || !mounted) return;
    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      await context.read<NotificationRepository>().send((
        title: _title.text.trim(),
        message: _message.text.trim(),
        category: _category!,
        target: _target.target,
        targetId: _targetId,
        url: _target == _TargetChoice.link ? _url.text.trim() : null,
      ));
      if (!mounted) return;
      showMessage(context, 'Bildirim gönderildi.');
      context.go(PanelRoutes.notifications);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _error = error.message;
      });
    }
  }

  Future<bool> _confirm() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bildirim herkese gönderilsin mi?'),
        content: Text(
          '“${_title.text.trim()}” bildirimini ${_category!.label} konusu açık '
          'olan bütün vatandaşlar görür. Gönderilen bildirim geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Herkese gönder'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  static String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Bu alan zorunludur.' : null;

  static String? _validateUrl(String? value) {
    final Uri? uri = Uri.tryParse((value ?? '').trim());
    final bool isValid = uri != null &&
        (uri.isScheme('https') || uri.isScheme('http')) &&
        uri.host.isNotEmpty;
    return isValid ? null : 'https:// ile başlayan bir adres girin.';
  }

  @override
  Widget build(BuildContext context) {
    return UnsavedChangesGuard(
      isDirty: _isDirty,
      isSaving: _isSending,
      child: PanelScaffold(
        title: 'Yeni bildirim',
        body: Form(
          key: _form,
          child: PanelList(
            children: [
              TextFormField(
                controller: _title,
                onChanged: (_) => _markDirty(),
                decoration: const InputDecoration(labelText: 'Başlık'),
                maxLength: 100,
                validator: _required,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _message,
                onChanged: (_) => _markDirty(),
                decoration: const InputDecoration(
                  labelText: 'Mesaj',
                  alignLabelWithHint: true,
                  contentPadding: EdgeInsets.all(AppSpacing.lg),
                ),
                maxLength: 500,
                minLines: 3,
                maxLines: 6,
                validator: _required,
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<NotificationCategory>(
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  helperText: 'Bu konuyu kapatan vatandaşlar bildirimi görmez.',
                ),
                items: [
                  for (final NotificationCategory category
                      in NotificationCategory.values)
                    // Talep bildirimleri kişiye özeldir.
                    if (category != NotificationCategory.whiteDesk)
                      DropdownMenuItem(
                        value: category,
                        child: Text(category.label),
                      ),
                ],
                onChanged: (value) {
                  _category = value;
                  _markDirty();
                },
                validator: (value) =>
                    value == null ? 'Bir kategori seçin.' : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              DropdownButtonFormField<_TargetChoice>(
                key: const ValueKey('target'),
                isExpanded: true,
                value: _target,
                decoration: const InputDecoration(
                  labelText: 'Dokununca açılacak yer (isteğe bağlı)',
                ),
                items: [
                  for (final _TargetChoice target in _TargetChoice.values)
                    DropdownMenuItem(value: target, child: Text(target.label)),
                ],
                onChanged: (value) => _selectTarget(value!),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (_target == _TargetChoice.link) ...[
                TextFormField(
                  controller: _url,
                  onChanged: (_) => _markDirty(),
                  decoration: const InputDecoration(
                    labelText: 'Web adresi',
                    hintText: 'https://',
                  ),
                  keyboardType: TextInputType.url,
                  maxLength: 1000,
                  validator: _validateUrl,
                ),
                const SizedBox(height: AppSpacing.lg),
              ] else if (_target.contentType != null) ...[
                _contentField(),
                const SizedBox(height: AppSpacing.lg),
              ],
              if (_error != null) ...[
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _isSending ? null : _send,
                  icon: const Icon(Icons.send_outlined),
                  label: Text(_isSending ? 'Gönderiliyor…' : 'Gönder'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contentField() {
    if (_contentError != null) {
      return StatusMessage(text: _contentError!, onRetry: _loadContents);
    }
    final List<AdminContent>? contents = _contents;
    if (contents == null) return const LinearProgressIndicator();
    return DropdownButtonFormField<String>(
      // Tür değişince önceki seçim taşınmaz.
      key: ValueKey(_target),
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Yayındaki ${_target.contentType!.singularLower}',
        helperText: contents.isEmpty ? 'Yayında kayıt yok.' : null,
      ),
      items: [
        for (final AdminContent item in contents)
          DropdownMenuItem(
            value: item.id,
            child: Text(item.title, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) {
        _targetId = value;
        _markDirty();
      },
      validator: (value) => value == null ? 'Bir kayıt seçin.' : null,
    );
  }
}
