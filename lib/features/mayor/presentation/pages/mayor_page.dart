import 'package:flutter/material.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../shared/utils/external_launcher.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/mayor_content.dart';

/// Belediye başkanının fotoğrafı ve özgeçmişi.
class MayorPage extends StatelessWidget {
  const MayorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return ModulePage(
      title: MayorContent.title,
      subtitle: MayorContent.name,
      fallbackRoute: AppRoutes.home,
      children: [
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 3 / 2,
                child: Image.asset(
                  MayorContent.photo,
                  fit: BoxFit.cover,
                  semanticLabel: '${MayorContent.name}, makam odasında',
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(MayorContent.name, style: textTheme.headlineMedium),
                    Text(
                      MayorContent.officialTitle,
                      style: textTheme.bodyMedium?.copyWith(
                        color: context.palette.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Özgeçmiş',
                  style: textTheme.titleMedium?.copyWith(
                    color: context.palette.brandText,
                  ),
                ),
              ),
              for (final String paragraph in MayorContent.biography) ...[
                const SizedBox(height: AppSpacing.md),
                Text(paragraph, style: textTheme.bodyLarge),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: TextButton.icon(
            onPressed: () => ExternalLauncher.open(
              context,
              MayorContent.source,
              errorMessage: 'Belediye sitesi açılamadı.',
            ),
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Kaynak: agri.bel.tr'),
          ),
        ),
      ],
    );
  }
}
