import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/models/news_article.dart';
import '../providers/news_provider.dart';
import 'news_card.dart';

/// Manşet ve "Son Haberler" listesi. Filtre veya arama etkinken manşet
/// yerine eşleşen tüm haberler "Sonuçlar" başlığıyla listelenir.
class NewsList extends StatelessWidget {
  const NewsList({super.key});

  @override
  Widget build(BuildContext context) {
    final NewsProvider provider = context.watch<NewsProvider>();
    final List<NewsArticle> articles = provider.visibleArticles;

    if (provider.errorMessage != null || articles.isEmpty) {
      return ListStatus(
        isLoading: provider.isLoading,
        errorMessage: provider.errorMessage,
        emptyMessage: provider.isFiltering
            ? 'Aramanıza uygun haber bulunamadı.'
            : 'Henüz haber bulunmuyor.',
        onRetry: provider.loadNews,
      );
    }

    final bool showFeatured = !provider.isFiltering;
    final List<NewsArticle> rest =
        showFeatured ? articles.sublist(1) : articles;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showFeatured) NewsCard(article: articles.first, isFeatured: true),
        if (showFeatured && rest.isNotEmpty)
          const SizedBox(height: AppSpacing.lg),
        if (rest.isNotEmpty)
          SectionHeader(title: showFeatured ? 'Son Haberler' : 'Sonuçlar'),
        for (final NewsArticle article in rest) ...[
          const SizedBox(height: AppSpacing.md),
          NewsCard(article: article),
        ],
      ],
    );
  }
}
