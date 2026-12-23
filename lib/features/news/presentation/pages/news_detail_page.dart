import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../shared/widgets/detail_placeholder_page.dart';
import '../../data/repositories/news_repository.dart';

/// Haber Detayı ekranı (yer tutucu).
class NewsDetailPage extends StatelessWidget {
  const NewsDetailPage({super.key, required this.articleId});

  final String articleId;

  @override
  Widget build(BuildContext context) {
    return DetailPlaceholderPage(
      title: 'Haber Detayı',
      message: 'Haberin tam metni yakında bu ekranda yer alacaktır.',
      loadItemTitle: () async =>
          (await context.read<NewsRepository>().findById(articleId))?.title,
    );
  }
}
