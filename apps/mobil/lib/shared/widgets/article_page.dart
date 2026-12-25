import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import '../../core/widgets/list_status.dart';
import 'category_date_row.dart';
import 'content_image.dart';
import 'module_page.dart';

/// [ArticlePage]'de gösterilen içerik.
class Article {
  const Article({
    required this.category,
    required this.date,
    required this.title,
    required this.content,
    this.summary,
    this.image,
    this.details,
  });

  final String category;
  final DateTime date;
  final String title;
  final String? summary;
  final String content;
  final ImageProvider? image;

  /// Başlığın altında gösterilen ek bilgiler.
  final Widget? details;
}

/// Duyuru, haber ve etkinliğin tam metnini gösteren ortak detay sayfası.
class ArticlePage extends StatefulWidget {
  const ArticlePage({
    super.key,
    required this.title,
    required this.fallbackRoute,
    required this.errorMessage,
    required this.missingMessage,
    required this.load,
  });

  final String title;
  final String fallbackRoute;
  final String errorMessage;

  /// Kayıt silinmiş veya yayından kalkmışsa gösterilir.
  final String missingMessage;

  /// Kayıt yoksa `null` döner.
  final Future<Article?> Function() load;

  @override
  State<ArticlePage> createState() => _ArticlePageState();
}

class _ArticlePageState extends State<ArticlePage> {
  late Future<Article?> _article = widget.load();

  @override
  Widget build(BuildContext context) {
    return ModulePage(
      title: widget.title,
      fallbackRoute: widget.fallbackRoute,
      children: [
        FutureBuilder<Article?>(
          future: _article,
          builder: (context, snapshot) {
            final Article? article = snapshot.data;
            final bool isLoading =
                snapshot.connectionState != ConnectionState.done;
            if (article == null || isLoading) {
              return ListStatus(
                isLoading: isLoading,
                errorMessage: !isLoading && snapshot.hasError
                    ? widget.errorMessage
                    : null,
                emptyMessage: widget.missingMessage,
                onRetry: () => setState(() {
                  _article = widget.load();
                }),
              );
            }
            return _ArticleBody(article: article);
          },
        ),
      ],
    );
  }
}

class _ArticleBody extends StatelessWidget {
  const _ArticleBody({required this.article});

  final Article article;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ImageProvider? image = article.image;
    final String? summary = article.summary;
    final Widget? details = article.details;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (image != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: ContentImage(image: image),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        CategoryDateRow(category: article.category, date: article.date),
        const SizedBox(height: AppSpacing.sm),
        Text(article.title, style: textTheme.titleLarge),
        if (summary != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(summary, style: textTheme.titleMedium),
        ],
        if (details != null) ...[
          const SizedBox(height: AppSpacing.md),
          details,
        ],
        if (article.content.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          SelectableText(article.content, style: textTheme.bodyMedium),
        ],
      ],
    );
  }
}
