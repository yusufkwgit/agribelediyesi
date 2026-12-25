import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/navigation_tile.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/repositories/application_guide_repository.dart';
import '../providers/application_guides_provider.dart';

/// Belediye işlemlerinin listesi; her biri gerekli belgeleri açar.
class ApplicationGuidesPage extends StatelessWidget {
  const ApplicationGuidesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ApplicationGuidesProvider>(
      create: (context) => ApplicationGuidesProvider(
        repository: context.read<ApplicationGuideRepository>(),
      )..load(),
      child: const _ApplicationGuidesView(),
    );
  }
}

class _ApplicationGuidesView extends StatelessWidget {
  const _ApplicationGuidesView();

  @override
  Widget build(BuildContext context) {
    final ApplicationGuidesProvider provider =
        context.watch<ApplicationGuidesProvider>();
    final List<ApplicationGuide> guides = provider.data ?? const [];

    return ModulePage(
      title: 'Başvuru Rehberi',
      subtitle: 'Gerekli belgeler ve başvuru adımları',
      fallbackRoute: AppRoutes.home,
      onRefresh: provider.load,
      children: [
        if (provider.errorMessage != null || guides.isEmpty)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: 'Başvuru rehberi henüz eklenmedi.',
            onRetry: provider.load,
          )
        else
          for (final ApplicationGuide guide in guides)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: NavigationTile(
                icon: Icons.description_outlined,
                title: guide.title,
                subtitle: guide.summary,
                onTap: () => context.push(AppRoutes.applicationGuide(guide.id)),
              ),
            ),
      ],
    );
  }
}
