import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../features/auth/auth_session.dart';
import '../features/auth/change_password_page.dart';
import '../features/auth/panel_user.dart';
import 'panel_theme.dart';
import 'routes.dart';
import 'theme_mode_controller.dart';

/// Panel sayfalarının ortak iskeleti: üst çubuk, hesap menüsü ve bölüm
/// sayfalarında gezinme (geniş ekranda yan çubuk, dar ekranda çekmece).
class PanelScaffold extends StatelessWidget {
  const PanelScaffold({
    super.key,
    required this.title,
    required this.body,
    this.section,
    this.floatingActionButton,
    this.canChangePassword = true,
  });

  final String title;
  final Widget body;

  /// Bölümün adresi; bölüm sayfalarında verilir. Formlarda verilmez; böylece
  /// kaydedilmemiş değişiklikler menüden çıkarak kaybedilemez.
  final String? section;
  final Widget? floatingActionButton;

  /// Hesap menüsünde şifre değiştirme seçeneği gösterilir.
  final bool canChangePassword;

  static const double _wideWidth = 840;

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
    final List<PanelSection> sections =
        section == null || user == null ? const [] : sectionsFor(user);
    final int index = sections.indexWhere((s) => s.route == section);
    // Yetkisiz bir bölümün adresi açıldıysa menüde seçili bölüm yoktur.
    final int? selected = index < 0 ? null : index;
    // Gezinme çubuğu en az iki bölüm ister.
    final bool hasMenu = sections.length > 1;
    final bool isWide = MediaQuery.sizeOf(context).width >= _wideWidth;

    final bool hasDrawer = hasMenu && !isWide;
    final bool goesHome = section != null && section != PanelRoutes.home;
    final bool canGoBack =
        goesHome || (ModalRoute.of(context)?.impliesAppBarDismissal ?? false);

    final Widget page = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PageHeader(title: title, canGoBack: canGoBack),
        Expanded(child: body),
      ],
    );

    final Widget scaffold = Scaffold(
      appBar: AppBar(
        // Geri düğmesi sayfa adının yanındadır.
        automaticallyImplyLeading: false,
        leading: hasDrawer ? const DrawerButton() : null,
        titleSpacing: hasDrawer ? 0 : null,
        title: const _PanelName(),
        actions: [
          const ThemeModeButton(),
          PopupMenuButton<void>(
            tooltip: 'Hesap',
            icon: const Icon(Icons.account_circle_outlined),
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: Text('${user?.fullName}\n${user?.email}'),
              ),
              if (canChangePassword)
                PopupMenuItem(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const ChangePasswordPage(),
                    ),
                  ),
                  child: const Text('Şifre değiştir'),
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
      drawer: hasDrawer
          ? _SectionDrawer(sections: sections, selected: selected)
          : null,
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        child: !hasMenu || !isWide
            ? page
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Bölümler kısa pencereye sığmayabilir.
                  LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: constraints.maxHeight),
                        child: IntrinsicHeight(
                          child: NavigationRail(
                            labelType: NavigationRailLabelType.all,
                            selectedIndex: selected,
                            onDestinationSelected: (index) =>
                                context.go(sections[index].route),
                            destinations: [
                              for (final PanelSection section in sections)
                                NavigationRailDestination(
                                  icon: Icon(section.icon),
                                  label: Text(section.label),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: page),
                ],
              ),
      ),
    );

    // Android'in geri tuşu uygulamayı kapatmak yerine düğmeyle aynı işi yapar.
    return goesHome
        ? PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) context.go(PanelRoutes.home);
            },
            child: scaffold,
          )
        : scaffold;
  }
}

/// Üst çubukta logo ve panelin adı. Dar ekrana sığması için küçülür.
class _PanelName extends StatelessWidget {
  const _PanelName();

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        const PanelLogo(size: 40),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ağrı Belediyesi',
                  style:
                      textTheme.titleMedium?.copyWith(color: AppColors.white),
                ),
                Text(
                  'Mobil Uygulama Yönetim Paneli',
                  style:
                      textTheme.labelMedium?.copyWith(color: AppColors.white),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Sayfanın sol üstündeki adı ve geri düğmesi.
class _PageHeader extends StatelessWidget {
  const _PageHeader({required this.title, required this.canGoBack});

  final String title;
  final bool canGoBack;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
          canGoBack ? AppSpacing.xs : AppSpacing.pageMargin,
          AppSpacing.sm,
          AppSpacing.pageMargin,
          0,
        ),
        child: SizedBox(
          height: 48,
          child: Row(
            children: [
              if (canGoBack) const BackButton(),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _SectionDrawer extends StatelessWidget {
  const _SectionDrawer({required this.sections, required this.selected});

  final List<PanelSection> sections;
  final int? selected;

  @override
  Widget build(BuildContext context) {
    return NavigationDrawer(
      selectedIndex: selected,
      onDestinationSelected: (index) {
        Navigator.pop(context);
        context.go(sections[index].route);
      },
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Row(
            children: [
              const PanelLogo(size: 56),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Ağrı Belediyesi',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
        ),
        for (final PanelSection section in sections)
          NavigationDrawerDestination(
            icon: Icon(section.icon),
            label: Text(section.label),
          ),
      ],
    );
  }
}

/// Geniş ekranda ortalanan, kaydırılabilir sayfa içeriği.
class PanelList extends StatelessWidget {
  const PanelList({
    super.key,
    required this.children,
    this.bottomPadding = AppSpacing.xl,
    this.maxWidth = 860,
  });

  final List<Widget> children;
  final double bottomPadding;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double side = ((constraints.maxWidth - maxWidth) / 2)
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

/// Listelerdeki satır; [onTap] verilirse dokunulabilir.
class PanelCard extends StatelessWidget {
  const PanelCard({super.key, this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      elevation: 0,
      color: palette.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: palette.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Boş liste veya hata bildirimi.
class StatusMessage extends StatelessWidget {
  const StatusMessage({
    super.key,
    required this.text,
    this.onRetry,
    this.retryLabel = 'Tekrar dene',
  });

  final String text;
  final VoidCallback? onRetry;
  final String retryLabel;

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
              child: Text(retryLabel),
            ),
          ],
        ],
      ),
    );
  }
}

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// Kalıcı silmeden önce onay ister.
Future<bool> confirmDelete(
  BuildContext context,
  String kind,
  String name,
) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('$kind silinsin mi?'),
      content: Text('“$name” kalıcı olarak silinecek.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Sil'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
