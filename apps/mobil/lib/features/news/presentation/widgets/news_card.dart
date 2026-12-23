import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../shared/widgets/category_date_row.dart';
import '../../data/models/news_article.dart';

/// Haber kartı. Görseli olan haberler üstte görselle, olmayanlar sağ oklu
/// satır olarak gösterilir. [isFeatured] büyük görsel, büyük başlık ve özet
/// içeren manşet görünümünü açar.
class NewsCard extends StatelessWidget {
  const NewsCard({super.key, required this.article, this.isFeatured = false});

  final NewsArticle article;
  final bool isFeatured;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String? imageAsset = article.imageAsset;
    final String? summary = article.summary;

    final Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CategoryDateRow(
          category: article.category.label,
          date: article.publishedAt,
        ),
        SizedBox(height: isFeatured ? AppSpacing.sm : AppSpacing.xs),
        Text(
          article.title,
          style: isFeatured ? textTheme.titleLarge : textTheme.titleMedium,
        ),
        if (isFeatured && summary != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            summary,
            style: textTheme.bodyMedium?.copyWith(
              color: context.palette.textSecondary,
            ),
          ),
        ],
      ],
    );

    return AppCard(
      onTap: () => context.push(AppRoutes.newsDetail(article.id)),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (imageAsset != null)
            AspectRatio(
              aspectRatio: isFeatured ? 2 : 2.5,
              child: Image.asset(
                imageAsset,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: imageAsset != null
                ? content
                : Row(
                    children: [
                      Expanded(child: content),
                      const SizedBox(width: AppSpacing.md),
                      Icon(
                        Icons.chevron_right,
                        size: 20,
                        color: context.palette.textSecondary,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
