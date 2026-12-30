import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../account/data/account_session.dart';
import '../../../contacts/data/contacts_content.dart';
import '../../../contacts/data/models/contact_entry.dart';
import '../../../contacts/presentation/widgets/hotline_card.dart';
import '../providers/white_desk_provider.dart';
import '../widgets/request_tile.dart';

/// "Beyaz Masa" sekmesi: hızlı arama, yeni talep ve taleplerin takibi.
class WhiteDeskPage extends StatefulWidget {
  const WhiteDeskPage({super.key});

  @override
  State<WhiteDeskPage> createState() => _WhiteDeskPageState();
}

class _WhiteDeskPageState extends State<WhiteDeskPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Uygulamaya dönünce durumlar güncel görünsün.
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<WhiteDeskProvider>().load(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final WhiteDeskProvider provider = context.watch<WhiteDeskProvider>();
    final List<CitizenRequest> requests = provider.requests;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Beyaz Masa'))),
      body: RefreshIndicator(
        onRefresh: provider.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.pageMargin),
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (int index, ContactEntry contact)
                      in ContactsContent.municipalHotlines.indexed) ...[
                    if (index > 0) const SizedBox(width: AppSpacing.md),
                    Expanded(child: HotlineCard(contact: contact)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.tr(
                  "Can güvenliğini ilgilendiren acil durumlarda 112'yi arayın."),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: () => context.push(AppRoutes.whiteDeskNew),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              icon: const Icon(Icons.edit_note),
              label: Text(context.tr('Yeni Talep Oluştur')),
            ),
            const SizedBox(height: AppSpacing.xl),
            SectionHeader(title: context.tr('Taleplerim')),
            const SizedBox(height: AppSpacing.md),
            if (context.watch<AccountSession>().status
                case final AccountStatus status
                when status == AccountStatus.signedOut ||
                    status == AccountStatus.signedIn) ...[
              Text(
                status == AccountStatus.signedIn
                    ? context.tr(
                        'Hesabınızla gönderdiğiniz talepler. Giriş yapmadan '
                        'gönderdiklerinizi takip koduyla sorgulayabilirsiniz.')
                    : context.tr(
                        'Talepleriniz bu cihazda izlenir. Giriş yaparsanız yeni '
                        'talepleriniz hesabınızda saklanır.'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (provider.errorMessage != null || requests.isEmpty)
              ListStatus(
                isLoading: provider.isLoading,
                errorMessage: provider.errorMessage,
                emptyMessage: context.tr('Henüz talebiniz bulunmuyor.'),
                onRetry: provider.load,
              ),
            for (final CitizenRequest item in requests)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: RequestTile(request: item),
              ),
            const SizedBox(height: AppSpacing.xl),
            SectionHeader(title: context.tr('Takip Koduyla Sorgula')),
            const SizedBox(height: AppSpacing.md),
            const _TrackingForm(),
          ],
        ),
      ),
    );
  }
}

/// Başka cihazdan gönderilmiş talebi koduyla açar.
class _TrackingForm extends StatefulWidget {
  const _TrackingForm();

  @override
  State<_TrackingForm> createState() => _TrackingFormState();
}

class _TrackingFormState extends State<_TrackingForm> {
  final TextEditingController _code = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _track() async {
    if (_isLoading) return;
    final String code = _code.text.trim();
    if (code.isEmpty) {
      setState(() => _error = context.tr('Takip kodunu yazın.'));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final CitizenRequest request =
          await context.read<WhiteDeskProvider>().track(code);
      if (!mounted) return;
      _code.clear();
      context.push(AppRoutes.whiteDeskRequest(request.trackingCode));
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            key: const ValueKey<String>('tracking-code'),
            controller: _code,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _track(),
            decoration: InputDecoration(
              hintText: 'BM-XXXXX-XXXXX',
              errorText: _error,
              errorMaxLines: 3,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        FilledButton(
          onPressed: _isLoading ? null : _track,
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          child: Text(context.tr('Sorgula')),
        ),
      ],
    );
  }
}
