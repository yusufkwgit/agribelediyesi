import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../core/widgets/navigation_tile.dart';
import '../../data/account_session.dart';
import 'account_form.dart';

/// Profil sekmesinin üst bölümü: misafire giriş, üyeye hesap işlemleri.
class AccountSection extends StatelessWidget {
  const AccountSection({super.key});

  @override
  Widget build(BuildContext context) {
    final AccountSession account = context.watch<AccountSession>();

    return switch (account.status) {
      AccountStatus.restoring => _Card(
          title: context.tr('Hesabınız açılıyor...'),
          text: context.tr('Lütfen bekleyin.'),
        ),
      AccountStatus.unreachable => _Card(
          title: context.tr('Hesabınıza ulaşılamadı'),
          text: context.tr('Bağlantınızı kontrol edip yeniden deneyin.'),
          actions: [
            OutlinedButton(
              onPressed: account.restore,
              child: Text(context.tr('Yeniden dene')),
            ),
            TextButton(
              onPressed: account.logout,
              child: Text(context.tr('Çıkış yap')),
            ),
          ],
        ),
      AccountStatus.signedOut => _Card(
          title: context.tr('Misafir Kullanıcı'),
          text: context.tr('Uygulamanın bütün bölümlerini giriş yapmadan '
              'kullanabilirsiniz. Giriş yaparsanız Beyaz Masa talepleriniz '
              'hesabınızda saklanır.'),
          actions: [
            FilledButton(
              onPressed: () => context.push(AppRoutes.login),
              child: Text(context.tr('Giriş Yap')),
            ),
            OutlinedButton(
              onPressed: () => context.push(AppRoutes.register),
              child: Text(context.tr('Kayıt Ol')),
            ),
          ],
        ),
      AccountStatus.signedIn => _SignedIn(user: account.user!),
    };
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.text,
    this.actions = const [],
  });

  final String title;
  final String text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconBox(
                icon: Icons.person_outline,
                size: 56,
                iconSize: 30,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs / 2),
                    Text(text, style: textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}

class _SignedIn extends StatelessWidget {
  const _SignedIn({required this.user});

  final CitizenAccount user;

  Future<void> _logout(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final AppLanguage language = context.language;
    await context.read<AccountSession>().logout();
    messenger
        .showSnackBar(SnackBar(content: Text(language.tr('Çıkış yapıldı.'))));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _Card(title: user.fullName, text: user.email),
        for (final (IconData icon, String title, VoidCallback onTap) in [
          (
            Icons.edit_outlined,
            context.tr('Adımı Düzenle'),
            () => showDialog<void>(
                  context: context,
                  builder: (_) => _NameDialog(name: user.fullName),
                ),
          ),
          (
            Icons.lock_outline,
            context.tr('Şifre Değiştir'),
            () => context.push(AppRoutes.changePassword),
          ),
          (Icons.logout, context.tr('Çıkış Yap'), () => _logout(context)),
          (
            Icons.delete_outline,
            context.tr('Hesabı Sil'),
            () => context.push(AppRoutes.deleteAccount),
          ),
        ]) ...[
          const SizedBox(height: AppSpacing.sm),
          NavigationTile(icon: icon, title: title, onTap: onTap),
        ],
      ],
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.name});

  final String name;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await context.read<AccountSession>().updateName(_name.text.trim());
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('Adımı Düzenle')),
      scrollable: true,
      content: AccountForm(
        submitLabel: context.tr('Kaydet'),
        onSubmit: _save,
        fields: [
          TextFormField(
            key: const ValueKey<String>('account-name'),
            controller: _name,
            maxLength: 150,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: context.tr('Ad soyad'),
              counterText: '',
            ),
            validator: AccountValidators.name,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tr('Vazgeç')),
        ),
      ],
    );
  }
}
