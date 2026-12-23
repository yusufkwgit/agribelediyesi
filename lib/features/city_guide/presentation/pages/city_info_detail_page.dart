import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/models/city_topic.dart';
import '../../data/repositories/city_guide_repository.dart';
import '../providers/city_guide_provider.dart';
import '../widgets/city_section_card.dart';

/// Tarihçe, Coğrafi Konum, Ekonomik Durum, Kültür Sanat ve Turizm
/// konularının ortak okuma sayfası.
class CityInfoDetailPage extends StatelessWidget {
  const CityInfoDetailPage({super.key, required this.topicId});

  final String topicId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CityGuideProvider>(
      create: (context) => CityGuideProvider(
        cityGuideRepository: context.read<CityGuideRepository>(),
      )..load(),
      child: _CityInfoDetailView(topicId: topicId),
    );
  }
}

class _CityInfoDetailView extends StatelessWidget {
  const _CityInfoDetailView({required this.topicId});

  final String topicId;

  @override
  Widget build(BuildContext context) {
    final CityGuideProvider provider = context.watch<CityGuideProvider>();
    final CityTopic? topic = provider.data?.findTopic(topicId);

    return ModulePage(
      title: topic?.title ?? "Ağrı'yı Tanıyın",
      subtitle: topic == null ? 'Şehir Rehberi' : "Ağrı'yı Tanıyın",
      children: [
        if (topic == null)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: 'Bu konuda bilgi bulunmuyor.',
            onRetry: provider.load,
          )
        else
          for (final (int index, CitySection section)
              in topic.sections.indexed) ...[
            if (section.group case final String group) ...[
              if (index > 0) const SizedBox(height: AppSpacing.md),
              SectionHeader(title: group),
              const SizedBox(height: AppSpacing.md),
            ],
            CitySectionCard(section: section),
            const SizedBox(height: AppSpacing.md),
          ],
      ],
    );
  }
}
