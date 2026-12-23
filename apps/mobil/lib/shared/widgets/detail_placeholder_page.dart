import 'package:flutter/material.dart';

import '../../core/widgets/placeholder_page.dart';

/// Haber, duyuru ve etkinlik detayları için ortak yer tutucu sayfa.
class DetailPlaceholderPage extends StatefulWidget {
  const DetailPlaceholderPage({
    super.key,
    required this.title,
    required this.message,
    required this.loadItemTitle,
  });

  final String title;
  final String message;

  /// Kaydın başlığını getirir; kayıt yoksa `null` döner.
  final Future<String?> Function() loadItemTitle;

  @override
  State<DetailPlaceholderPage> createState() => _DetailPlaceholderPageState();
}

class _DetailPlaceholderPageState extends State<DetailPlaceholderPage> {
  late final Future<String?> _itemTitle = widget.loadItemTitle();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _itemTitle,
      builder: (context, snapshot) {
        final String? itemTitle = snapshot.data;
        return PlaceholderPage(
          title: widget.title,
          icon: Icons.article_outlined,
          description: itemTitle == null
              ? PlaceholderPage.defaultDescription
              : '$itemTitle\n\n${widget.message}',
        );
      },
    );
  }
}
