import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../contacts/data/contacts_content.dart';
import '../../../contacts/data/models/contact_entry.dart';
import '../../../contacts/presentation/widgets/hotline_card.dart';
import '../../data/models/citizen_request.dart';
import '../providers/white_desk_provider.dart';
import '../widgets/prototype_notice.dart';
import '../widgets/request_tile.dart';

/// "Beyaz Masa" sekmesi: hızlı arama, yeni talep ve kullanıcının talepleri.
class WhiteDeskPage extends StatelessWidget {
  const WhiteDeskPage({super.key});

  @override
  Widget build(BuildContext context) {
    final WhiteDeskProvider provider = context.watch<WhiteDeskProvider>();
    final List<CitizenRequest> requests = provider.requests;

    return Scaffold(
      appBar: AppBar(title: const Text('Beyaz Masa')),
      body: RefreshIndicator(
        onRefresh: provider.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.pageMargin),
          children: [
            const PrototypeNotice(),
            const SizedBox(height: AppSpacing.lg),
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
              "Can güvenliğini ilgilendiren acil durumlarda 112'yi arayın.",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: () => context.push(AppRoutes.whiteDeskNew),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              icon: const Icon(Icons.edit_note),
              label: const Text('Yeni Talep Oluştur'),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(title: 'Taleplerim'),
            const SizedBox(height: AppSpacing.md),
            if (provider.errorMessage != null || requests.isEmpty)
              ListStatus(
                isLoading: provider.isLoading,
                errorMessage: provider.errorMessage,
                emptyMessage: 'Henüz talebiniz bulunmuyor.',
                onRetry: provider.load,
              )
            else
              for (final CitizenRequest item in requests)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: RequestTile(request: item),
                ),
          ],
        ),
      ),
    );
  }
}
