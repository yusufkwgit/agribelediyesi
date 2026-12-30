import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../core/widgets/app_card.dart';
import '../providers/white_desk_provider.dart';

/// Çözülen talep için bir kez verilebilen 1–5 yıldız; verildiyse salt okunur.
class RequestRating extends StatefulWidget {
  const RequestRating({super.key, required this.request});

  final CitizenRequest request;

  @override
  State<RequestRating> createState() => _RequestRatingState();
}

class _RequestRatingState extends State<RequestRating> {
  static const int _max = 5;

  int _selected = 0;
  bool _isSending = false;

  Future<void> _send() async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _isSending = true);
    try {
      await context
          .read<WhiteDeskProvider>()
          .rate(widget.request.trackingCode, _selected);
    } on ApiException catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color color = context.palette.warning;
    final int? rating = widget.request.rating;

    if (rating != null) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              label: context.tr('{sayi} yıldız', {'sayi': rating}),
              child: Row(
                children: [
                  for (int star = 1; star <= _max; star++)
                    Icon(
                      star <= rating ? Icons.star : Icons.star_border,
                      color: color,
                      size: 32,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.tr('Değerlendirmeniz için teşekkür ederiz.'),
              style: textTheme.bodyLarge,
            ),
          ],
        ),
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('Sonuçtan ne kadar memnun kaldınız?'),
            style: textTheme.bodyLarge,
          ),
          Row(
            children: [
              for (int star = 1; star <= _max; star++)
                IconButton(
                  tooltip: context.tr('{sayi} yıldız', {'sayi': star}),
                  isSelected: star == _selected,
                  onPressed: _isSending
                      ? null
                      : () => setState(() => _selected = star),
                  icon: Icon(
                    star <= _selected ? Icons.star : Icons.star_border,
                    color: color,
                    size: 32,
                  ),
                ),
            ],
          ),
          Text(
            context.tr(
              'İsteğe bağlıdır. Puan bir kez verilir, sonradan '
              'değiştirilemez.',
            ),
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: _selected == 0 || _isSending ? null : _send,
            child: Text(
              _isSending
                  ? context.tr('Gönderiliyor...')
                  : context.tr('Puanı Gönder'),
            ),
          ),
        ],
      ),
    );
  }
}
