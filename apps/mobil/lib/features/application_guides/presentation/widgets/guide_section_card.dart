import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/app_card.dart';

/// Dokununca açılan rehber başlığı; `- ` ile başlayan satırlar maddedir.
class GuideSectionCard extends StatelessWidget {
  const GuideSectionCard({
    super.key,
    required this.section,
    required this.isInitiallyOpen,
  });

  final GuideSection section;
  final bool isInitiallyOpen;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;

    return AppCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        initiallyExpanded: isInitiallyOpen,
        // Kartın kendi kenarlığı var.
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: palette.accent,
        collapsedIconColor: palette.textSecondary,
        tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        title: Text(section.title, style: textTheme.titleMedium),
        children: [
          for (final (:String text, :bool isBullet) in section.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isBullet)
                    ExcludeSemantics(
                      child: SizedBox(
                        width: AppSpacing.lg,
                        child: Text(
                          '•',
                          style: textTheme.bodyMedium
                              ?.copyWith(color: palette.accent),
                        ),
                      ),
                    ),
                  Expanded(child: Text(text, style: textTheme.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
