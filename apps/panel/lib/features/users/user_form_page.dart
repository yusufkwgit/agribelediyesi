import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../../app/unsaved_changes_guard.dart';
import '../auth/auth_session.dart';
import '../auth/panel_user.dart';
import 'staff_user.dart';
import 'temporary_password_dialog.dart';
import 'user_repository.dart';

/// Kullanıcı ekleme, düzenleme ve şifre sıfırlama. [userId] yoksa yeni kayıttır.
class UserFormPage extends StatefulWidget {
  const UserFormPage({super.key, this.userId});

  final String? userId;

  @override
  State<UserFormPage> createState() => _UserFormPageState();
}

class _UserFormPageState extends State<UserFormPage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _fullName = TextEditingController();
  final TextEditingController _email = TextEditingController();
  Set<PanelRole> _roles = {};
  bool _isActive = true;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isDirty = false;
  String? _loadError;
  String? _saveError;

  bool get _isNew => widget.userId == null;

  /// Yönetici kendi yetkisini ve durumunu değiştiremez.
  late final bool _isSelf =
      widget.userId == context.read<AuthSession>().user?.id;

  @override
  void initState() {
    super.initState();
    if (!_isNew) _load();
  }

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final StaffUser user =
          await context.read<UserRepository>().fetch(widget.userId!);
      if (!mounted) return;
      _fullName.text = user.fullName;
      _email.text = user.email;
      _roles = user.roles;
      _isActive = user.isActive;
    } on ApiException catch (error) {
      _loadError = error.message;
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _save() async {
    if (_isSaving || !_form.currentState!.validate()) return;
    final StaffUserDraft draft = (
      fullName: _fullName.text.trim(),
      email: _email.text.trim(),
      roles: _roles,
      isActive: _isActive,
    );
    final AuthSession session = context.read<AuthSession>();
    await _run((repository) async {
      if (_isNew) {
        final String password = await repository.create(draft);
        if (!mounted) return;
        await showTemporaryPassword(
          context,
          email: draft.email,
          password: password,
        );
      } else {
        await repository.update(widget.userId!, draft);
        if (_isSelf) await session.reloadUser();
      }
      if (!mounted) return;
      showMessage(
        context,
        _isNew ? 'Kullanıcı eklendi.' : 'Kullanıcı kaydedildi.',
      );
      context.go(PanelRoutes.users);
    });
  }

  Future<void> _resetPassword() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Şifre sıfırlansın mı?'),
        content: const Text(
          'Kullanıcının açık oturumları kapanır ve yeni bir geçici şifre '
          'verilir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sıfırla'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run((repository) async {
      final StaffUser user = await repository.fetch(widget.userId!);
      final String password = await repository.resetPassword(user.id);
      if (!mounted) return;
      await showTemporaryPassword(
        context,
        email: user.email,
        password: password,
      );
      if (mounted) setState(() => _isSaving = false);
    });
  }

  Future<void> _run(Future<void> Function(UserRepository) action) async {
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      await action(context.read<UserRepository>());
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

  @override
  Widget build(BuildContext context) {
    return UnsavedChangesGuard(
      isDirty: _isDirty,
      isSaving: _isSaving,
      onLeave: () => context.go(PanelRoutes.users),
      child: PanelScaffold(
        title: _isNew ? 'Yeni kullanıcı' : 'Kullanıcı düzenle',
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
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Form(
      key: _form,
      child: PanelList(
        children: [
          TextFormField(
            controller: _fullName,
            onChanged: (_) => _markDirty(),
            decoration: const InputDecoration(labelText: 'Ad soyad'),
            textCapitalization: TextCapitalization.words,
            maxLength: 150,
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Bu alan zorunludur.' : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _email,
            onChanged: (_) => _markDirty(),
            decoration: const InputDecoration(
              labelText: 'E-posta',
              helperText: 'Panele bu adresle girer.',
            ),
            keyboardType: TextInputType.emailAddress,
            validator: (value) => (value ?? '').contains('@')
                ? null
                : 'Geçerli bir e-posta girin.',
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Yetkiler', style: textTheme.titleMedium),
          if (_isSelf)
            Text(
              'Kendi yetkinizi ve durumunuzu değiştiremezsiniz.',
              style: textTheme.bodySmall,
            ),
          FormField<void>(
            validator: (_) => _roles.isEmpty ? 'En az bir yetki seçin.' : null,
            builder: (field) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final PanelRole role in PanelRole.values)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(role.label),
                    subtitle: Text(role.description),
                    value: _roles.contains(role),
                    onChanged: _isSelf
                        ? null
                        : (selected) => setState(() {
                              _roles = {
                                ..._roles.where((r) => r != role),
                                if (selected!) role,
                              };
                              _isDirty = true;
                            }),
                  ),
                if (field.hasError)
                  Text(
                    field.errorText!,
                    style: TextStyle(color: context.palette.error),
                  ),
              ],
            ),
          ),
          const Divider(height: AppSpacing.xl),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Aktif'),
            subtitle: Text(
              _isActive
                  ? 'Panele giriş yapabilir.'
                  : 'Giriş yapamaz, açık oturumları kapanır.',
            ),
            value: _isActive,
            onChanged: _isSelf
                ? null
                : (value) => setState(() {
                      _isActive = value;
                      _isDirty = true;
                    }),
          ),
          if (_saveError != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(_saveError!, style: TextStyle(color: context.palette.error)),
          ],
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              if (!_isNew && !_isSelf)
                OutlinedButton(
                  onPressed: _isSaving ? null : _resetPassword,
                  child: const Text('Şifre sıfırla'),
                ),
              const Spacer(),
              FilledButton(
                onPressed: _isSaving ? null : _save,
                child: Text(_isSaving ? 'Bekleyin…' : 'Kaydet'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
