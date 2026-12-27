import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/account_session.dart';
import '../widgets/account_form.dart';

/// Hesap şifreyle onaylanarak silinir.
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final TextEditingController _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await context.read<AccountSession>().deleteAccount(_password.text);
    messenger.showSnackBar(
      const SnackBar(content: Text('Hesabınız silindi.')),
    );
    if (mounted) context.go(AppRoutes.profile);
  }

  @override
  Widget build(BuildContext context) {
    return ModulePage(
      title: 'Hesabı Sil',
      fallbackRoute: AppRoutes.profile,
      children: [
        Text(
          'Hesabınız, adınız ve e-postanız kalıcı olarak silinir; bu işlem '
          'geri alınamaz.\n\n'
          'Gönderdiğiniz Beyaz Masa talepleri, içlerindeki iletişim '
          'bilgileriyle birlikte belediye kaydında kalır ama hesabınıza bağlı '
          'olmaz. İzlemeye devam etmek istediklerinizin takip kodunu önce not '
          'alın.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.xl),
        AccountForm(
          submitLabel: 'Hesabımı Kalıcı Olarak Sil',
          onSubmit: _submit,
          fields: [
            PasswordField(
              key: const ValueKey<String>('account-password'),
              controller: _password,
              label: 'Onaylamak için şifreniz',
              validator: AccountValidators.currentPassword,
            ),
          ],
        ),
      ],
    );
  }
}
