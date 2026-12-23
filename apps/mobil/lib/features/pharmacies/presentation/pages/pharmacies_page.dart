import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/category_filter_bar.dart';
import '../../../../core/widgets/info_bar.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../shared/utils/date_formatter.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/models/pharmacy.dart';
import '../../data/repositories/pharmacy_repository.dart';
import '../providers/pharmacies_provider.dart';
import '../widgets/pharmacy_card.dart';

/// Nöbetçi Eczaneler ekranı.
class PharmaciesPage extends StatelessWidget {
  const PharmaciesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<PharmaciesProvider>(
      create: (context) => PharmaciesProvider(
        pharmacyRepository: context.read<PharmacyRepository>(),
      )..load(),
      child: const _PharmaciesView(),
    );
  }
}

class _PharmaciesView extends StatelessWidget {
  const _PharmaciesView();

  @override
  Widget build(BuildContext context) {
    final PharmaciesProvider provider = context.watch<PharmaciesProvider>();
    final DutyRoster? roster = provider.data;
    final List<Pharmacy> pharmacies = provider.visiblePharmacies;

    return ModulePage(
      title: 'Nöbetçi Eczaneler',
      subtitle: 'Ağrı Eczacı Odası Güncel Listesi',
      onRefresh: provider.load,
      children: [
        CategoryFilterBar<District>(
          options: District.values,
          labelOf: (district) => district.label,
          selected: provider.district,
          showAll: false,
          onSelected: (district) {
            if (district != null) provider.selectDistrict(district);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        if (roster != null && provider.errorMessage == null)
          InfoBar(
            label: DateFormatter.long(roster.date),
            info: '${roster.hours} Nöbetçi',
          ),
        if (provider.errorMessage != null || pharmacies.isEmpty)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: '${provider.district.label} için nöbetçi eczane '
                'bilgisi bulunmuyor.',
            onRetry: provider.load,
          )
        else
          for (final Pharmacy item in pharmacies) ...[
            const SizedBox(height: AppSpacing.md),
            PharmacyCard(pharmacy: item),
          ],
      ],
    );
  }
}
