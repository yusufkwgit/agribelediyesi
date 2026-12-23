import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/category_filter_bar.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/models/news_article.dart';
import '../../data/repositories/news_repository.dart';
import '../providers/news_provider.dart';
import '../widgets/news_list.dart';

/// Haberler ekranı. Filtre ve arama durumu sayfayla birlikte yaşar.
class NewsPage extends StatelessWidget {
  const NewsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<NewsProvider>(
      create: (context) => NewsProvider(
        newsRepository: context.read<NewsRepository>(),
      )..loadNews(),
      child: const _NewsView(),
    );
  }
}

class _NewsView extends StatelessWidget {
  const _NewsView();

  @override
  Widget build(BuildContext context) {
    final NewsProvider provider = context.watch<NewsProvider>();

    return ModulePage(
      title: 'Haberler',
      onRefresh: provider.loadNews,
      children: [
        AppSearchBar(
          hintText: 'Haberlerde ara...',
          onChanged: provider.search,
        ),
        const SizedBox(height: AppSpacing.sm),
        CategoryFilterBar<NewsCategory>(
          options: NewsCategory.values,
          labelOf: (category) => category.label,
          selected: provider.selectedCategory,
          onSelected: provider.selectCategory,
        ),
        const SizedBox(height: AppSpacing.md),
        const NewsList(),
      ],
    );
  }
}
