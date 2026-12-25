import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../shared/utils/external_launcher.dart';
import '../../../../shared/utils/phone_launcher.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/repositories/application_guide_repository.dart';
import '../providers/application_guides_provider.dart';
import '../widgets/guide_section_card.dart';

/// Bir işlemin açılır başlıkları, online başvuru ve arama düğmeleri.
class ApplicationGuideDetailPage extends StatelessWidget {
  const ApplicationGuideDetailPage({super.key, required this.guideId});

  final String guideId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ApplicationGuideProvider>(
      create: (context) => ApplicationGuideProvider(
        repository: context.read<ApplicationGuideRepository>(),
        guideId: guideId,
      )..load(),
      child: const _ApplicationGuideDetailView(),
    );
  }
}

class _ApplicationGuideDetailView extends StatelessWidget {
  const _ApplicationGuideDetailView();

  @override
  Widget build(BuildContext context) {
    final ApplicationGuideProvider provider =
        context.watch<ApplicationGuideProvider>();
    final ApplicationGuide? guide = provider.data;

    return ModulePage(
      title: guide?.title ?? 'Başvuru Rehberi',
      subtitle: 'Başvuru Rehberi',
      fallbackRoute: AppRoutes.applicationGuides,
      onRefresh: provider.load,
      children: guide == null || provider.errorMessage != null
          ? [
              ListStatus(
                isLoading: provider.isLoading,
                errorMessage: provider.errorMessage,
                emptyMessage: 'Rehber bulunmuyor.',
                onRetry: provider.load,
              ),
            ]
          : _buildGuide(context, guide),
    );
  }

  List<Widget> _buildGuide(BuildContext context, ApplicationGuide guide) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String? unitPhone = guide.phone;
    final String phone = unitPhone ?? AppConstants.switchboardPhoneDisplay;

    return [
      if (guide.summary case final String summary) ...[
        Text(summary, style: textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.lg),
      ],
      for (final (int index, GuideSection section) in guide.sections.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: GuideSectionCard(
            key: PageStorageKey<String>('section-$index'),
            section: section,
            isInitiallyOpen: guide.sections.length == 1,
          ),
        ),
      const SizedBox(height: AppSpacing.lg),
      if (guide.onlineUrl case final Uri url) ...[
        FilledButton.icon(
          onPressed: () => ExternalLauncher.open(
            context,
            url,
            errorMessage: 'Online işlem sayfası açılamadı.',
          ),
          icon: const Icon(Icons.open_in_new, size: 18),
          label: const Text('Online İşlem Sayfası'),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
      OutlinedButton.icon(
        onPressed: () => PhoneLauncher.call(context, phone),
        icon: const Icon(Icons.call_outlined, size: 18),
        label: Text(
          unitPhone == null ? 'Santrali Ara · $phone' : 'Birimi Ara · $phone',
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      Text(
        'İstenen belgeler değişebilir; gelmeden önce arayıp teyit edin.\n'
        'Son güncelleme: ${DateFormatter.long(guide.updatedAt)}',
        textAlign: TextAlign.center,
        style: textTheme.bodySmall,
      ),
    ];
  }
}
