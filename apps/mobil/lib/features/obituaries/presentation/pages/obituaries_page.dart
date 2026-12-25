import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/info_bar.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/repositories/obituary_repository.dart';
import '../providers/obituaries_provider.dart';
import '../widgets/obituary_card.dart';

/// Vefat İlanları ekranı.
class ObituariesPage extends StatelessWidget {
  const ObituariesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ObituariesProvider>(
      create: (context) => ObituariesProvider(
        obituaryRepository: context.read<ObituaryRepository>(),
      )..load(),
      child: const _ObituariesView(),
    );
  }
}

class _ObituariesView extends StatelessWidget {
  const _ObituariesView();

  static String _dayPrefix(DateTime day) =>
      DateFormatter.isoDate(day) == DateFormatter.isoDate(TurkeyTime.now())
          ? 'Bugün '
          : '';

  @override
  Widget build(BuildContext context) {
    final ObituariesProvider provider = context.watch<ObituariesProvider>();
    final List<List<Obituary>> days = provider.visibleDays;

    return ModulePage(
      title: 'Vefat İlanları',
      subtitle: 'Mezarlıklar Müdürlüğü',
      onRefresh: provider.load,
      children: [
        AppSearchBar(
          hintText: 'İsim veya mahalle ara...',
          onChanged: provider.search,
        ),
        if (provider.errorMessage != null || days.isEmpty)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: provider.isSearching
                ? 'Aramanıza uygun ilan bulunamadı.'
                : 'Güncel vefat ilanı bulunmuyor.',
            onRetry: provider.load,
          )
        else
          for (final List<Obituary> items in days) ...[
            const SizedBox(height: AppSpacing.md),
            InfoBar(
              label: DateFormatter.long(items.first.funeralDate),
              info: '${_dayPrefix(items.first.funeralDate)}'
                  '${items.length} Defin İlanı',
            ),
            for (final Obituary item in items) ...[
              const SizedBox(height: AppSpacing.md),
              ObituaryCard(obituary: item),
            ],
          ],
      ],
    );
  }
}
