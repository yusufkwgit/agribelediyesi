import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/info_bar.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../shared/utils/date_formatter.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/models/obituary.dart';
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

  @override
  Widget build(BuildContext context) {
    final ObituariesProvider provider = context.watch<ObituariesProvider>();
    final DailyObituaries? today = provider.data;
    final List<Obituary> obituaries = provider.visibleObituaries;

    return ModulePage(
      title: 'Vefat İlanları',
      subtitle: 'Mezarlıklar Müdürlüğü',
      onRefresh: provider.load,
      children: [
        AppSearchBar(
          hintText: 'İsim veya mahalle ara...',
          onChanged: provider.search,
        ),
        const SizedBox(height: AppSpacing.md),
        if (today != null && provider.errorMessage == null)
          InfoBar(
            label: DateFormatter.long(today.date),
            info: 'Bugün ${today.items.length} Defin İlanı',
          ),
        if (provider.errorMessage != null || obituaries.isEmpty)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: provider.isSearching
                ? 'Aramanıza uygun ilan bulunamadı.'
                : 'Bugün için vefat ilanı bulunmuyor.',
            onRetry: provider.load,
          )
        else
          for (final Obituary item in obituaries) ...[
            const SizedBox(height: AppSpacing.md),
            ObituaryCard(obituary: item),
          ],
      ],
    );
  }
}
