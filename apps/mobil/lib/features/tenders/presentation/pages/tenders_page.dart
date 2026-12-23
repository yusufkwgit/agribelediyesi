import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/info_bar.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../shared/utils/external_launcher.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/models/tender.dart';
import '../../data/repositories/tender_repository.dart';
import '../providers/tenders_provider.dart';
import '../widgets/tender_tile.dart';

/// İhale İlanları ekranı.
class TendersPage extends StatelessWidget {
  const TendersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<TendersProvider>(
      create: (context) => TendersProvider(
        tenderRepository: context.read<TenderRepository>(),
      )..load(),
      child: const _TendersView(),
    );
  }
}

class _TendersView extends StatelessWidget {
  const _TendersView();

  @override
  Widget build(BuildContext context) {
    final TendersProvider provider = context.watch<TendersProvider>();
    final List<Tender> tenders = provider.data ?? const [];

    return ModulePage(
      title: 'İhale İlanları',
      subtitle: 'Kiralama, satış ve yapım ihaleleri',
      fallbackRoute: AppRoutes.home,
      onRefresh: provider.load,
      children: [
        if (provider.errorMessage != null || tenders.isEmpty)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: 'Yayında ihale ilanı bulunmuyor.',
            onRetry: provider.load,
          )
        else ...[
          InfoBar(
            label: 'Son ${tenders.length} ilan',
            info: 'Şartname ve ihale tarihi resmi sayfada',
          ),
          for (final Tender item in tenders) ...[
            const SizedBox(height: AppSpacing.md),
            TenderTile(tender: item),
          ],
        ],
        const SizedBox(height: AppSpacing.lg),
        OutlinedButton.icon(
          onPressed: () => ExternalLauncher.open(
            context,
            MockTenderRepository.allTendersUrl,
            errorMessage: 'Belediye sitesi açılamadı.',
          ),
          icon: const Icon(Icons.open_in_new, size: 16),
          label: const Text('Tüm İlanlar (agri.bel.tr)'),
        ),
      ],
    );
  }
}
