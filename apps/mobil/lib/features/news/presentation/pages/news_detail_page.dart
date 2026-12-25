import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../shared/widgets/article_page.dart';
import '../../data/repositories/news_repository.dart';

/// Haberin görselini ve tam metnini gösterir.
class NewsDetailPage extends StatelessWidget {
  const NewsDetailPage({super.key, required this.articleId});

  final String articleId;

  @override
  Widget build(BuildContext context) {
    return ArticlePage(
      title: 'Haber Detayı',
      fallbackRoute: AppRoutes.news,
      errorMessage: 'Haber yüklenemedi.',
      missingMessage: 'Bu haber yayında değil.',
      load: () async {
        final NewsArticle? item =
            await context.read<NewsRepository>().findById(articleId);
        if (item == null) return null;
        return Article(
          category: item.category.label,
          date: item.publishedAt,
          title: item.title,
          summary: item.summary,
          content: item.content,
          image: item.image,
        );
      },
    );
  }
}
