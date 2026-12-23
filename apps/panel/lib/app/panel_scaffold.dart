import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/auth/auth_session.dart';
import '../features/auth/panel_user.dart';

/// Panel sayfalarının ortak iskeleti: üst çubuk ve hesap menüsü.
class PanelScaffold extends StatelessWidget {
  const PanelScaffold({
    super.key,
    required this.title,
    required this.body,
    this.floatingActionButton,
  });

  final String title;
  final Widget body;
  final Widget? floatingActionButton;

  Future<void> _logout(BuildContext context) async {
    try {
      await context.read<AuthSession>().logout();
    } on ApiException catch (error) {
      if (context.mounted) {
        showMessage(context, 'Çıkış yapılamadı. ${error.message}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final PanelUser? user = context.watch<AuthSession>().user;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          PopupMenuButton<void>(
            tooltip: 'Hesap',
            icon: const Icon(Icons.account_circle_outlined),
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: Text('${user?.fullName}\n${user?.email}'),
              ),
              PopupMenuItem(
                onTap: () => _logout(context),
                child: const Text('Çıkış yap'),
              ),
            ],
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      floatingActionButton: floatingActionButton,
      body: SafeArea(child: body),
    );
  }
}

/// Geniş ekranda ortalanan, kaydırılabilir sayfa içeriği.
class PanelList extends StatelessWidget {
  const PanelList({
    super.key,
    required this.children,
    this.bottomPadding = AppSpacing.xl,
  });

  static const double _maxWidth = 860;

  final List<Widget> children;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double side = ((constraints.maxWidth - _maxWidth) / 2)
            .clamp(AppSpacing.pageMargin, double.infinity);
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            side,
            AppSpacing.lg,
            side,
            bottomPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        );
      },
    );
  }
}

/// Boş liste veya hata bildirimi.
class StatusMessage extends StatelessWidget {
  const StatusMessage({super.key, required this.text, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Tekrar dene'),
            ),
          ],
        ],
      ),
    );
  }
}

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
