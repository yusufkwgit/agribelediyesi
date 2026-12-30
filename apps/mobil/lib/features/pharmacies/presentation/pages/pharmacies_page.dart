import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../core/widgets/category_filter_bar.dart';
import '../../../../core/widgets/info_bar.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../shared/widgets/module_page.dart';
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
      title: context.tr('Nöbetçi Eczaneler'),
      subtitle: context.tr('Merkez ve İlçeler'),
      onRefresh: provider.load,
      children: [
        CategoryFilterBar<District>(
          options: District.values,
          labelOf: (district) => context.tr(district.label),
          selected: provider.district,
          showAll: false,
          onSelected: (district) {
            if (district != null) provider.selectDistrict(district);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        if (roster?.hours case final String hours
            when provider.errorMessage == null)
          InfoBar(
            label: context.language.date(roster!.date),
            info: context.tr('{saat} Nöbetçi', {'saat': hours}),
          ),
        if (provider.errorMessage != null || pharmacies.isEmpty)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: context.tr(
              '{ilce} için nöbetçi eczane bilgisi bulunmuyor.',
              {'ilce': context.tr(provider.district.label)},
            ),
            onRetry: provider.load,
          )
        else
          for (final Pharmacy item in pharmacies) ...[
            const SizedBox(height: AppSpacing.md),
            PharmacyCard(
              pharmacy: item,
              isOpen: roster!.isOnDutyAt(TurkeyTime.now()),
            ),
          ],
      ],
    );
  }
}
