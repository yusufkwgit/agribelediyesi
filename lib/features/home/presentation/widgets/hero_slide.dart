import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../shared/utils/date_formatter.dart';
import '../../../../shared/utils/phone_launcher.dart';
import '../../../mayor/data/mayor_content.dart';
import '../../../news/data/models/news_article.dart';

/// Ana sayfa banner'ındaki slaytların ortak iskeleti: görsel, koyu katman ve
/// alta yaslı içerik. Görsel yoksa veya açılamazsa lacivert-mavi geçiş görünür.
class HeroSlide extends StatelessWidget {
  const HeroSlide({
    super.key,
    required this.children,
    this.imageAsset,
    this.imageLabel,
    this.topOverlayAlpha = 0,
  });

  static const double minHeight = 208;

  final List<Widget> children;
  final String? imageAsset;

  /// Verilmezse görsel ekran okuyucuya bildirilmez.
  final String? imageLabel;

  /// Koyu katmanın üst kenardaki opaklığı.
  final double topOverlayAlpha;

  @override
  Widget build(BuildContext context) {
    final String? imageAsset = this.imageAsset;

    return Stack(
      fit: StackFit.passthrough,
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: [AppColors.navy, AppColors.blue],
              ),
            ),
          ),
        ),
        if (imageAsset != null) ...[
          Positioned.fill(
            child: Image.asset(
              imageAsset,
              fit: BoxFit.cover,
              semanticLabel: imageLabel,
              excludeFromSemantics: imageLabel == null,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    AppColors.heroOverlay,
                    AppColors.heroOverlay.withValues(alpha: 0.65),
                    AppColors.heroOverlay.withValues(alpha: topOverlayAlpha),
                  ],
                ),
              ),
            ),
          ),
        ],
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: children,
            ),
          ),
        ),
      ],
    );
  }
}

/// Ağrı Dağı görselli "Beyaz Masa" slaytı.
class WhiteDeskSlide extends StatelessWidget {
  const WhiteDeskSlide({super.key});

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return HeroSlide(
      imageAsset: AppAssets.heroMountain,
      imageLabel: 'Gün doğumunda Ağrı Dağı manzarası',
      children: [
        StatusBadge(
          label: '7/24 Beyaz Masa',
          backgroundColor: AppColors.white.withValues(alpha: 0.9),
          foregroundColor: AppColors.textPrimary,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Ağrı İçin Kesintisiz Hizmet',
          style: textTheme.headlineMedium?.copyWith(color: AppColors.white),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Talep, öneri ve arıza bildirimlerinizi doğrudan iletin.',
          style: textTheme.bodySmall?.copyWith(color: AppColors.background),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            FilledButton.icon(
              onPressed: () => PhoneLauncher.call(
                context,
                AppConstants.whiteDeskPhone,
              ),
              style: FilledButton.styleFrom(backgroundColor: AppColors.blue),
              icon: const Icon(Icons.call, size: 18),
              label: const Text("Alo 153'ü Ara"),
            ),
            FilledButton(
              onPressed: () => context.go(AppRoutes.whiteDesk),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.white,
                foregroundColor: AppColors.textPrimary,
              ),
              child: const Text('Talep Bildir'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Belediye başkanının fotoğraflı slaytı; dokununca özgeçmiş açılır.
class MayorSlide extends StatelessWidget {
  const MayorSlide({super.key});

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    void open() => context.push(AppRoutes.mayor);

    return GestureDetector(
      onTap: open,
      child: HeroSlide(
        imageAsset: MayorContent.photo,
        imageLabel: '${MayorContent.name}, makam odasında',
        topOverlayAlpha: 0.2,
        children: [
          Text(
            MayorContent.name,
            style: textTheme.headlineMedium?.copyWith(color: AppColors.white),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            MayorContent.officialTitle,
            style: textTheme.bodySmall?.copyWith(color: AppColors.background),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: open,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.textPrimary,
            ),
            child: const Text('Özgeçmişi Oku'),
          ),
        ],
      ),
    );
  }
}

/// Tek bir haberi gösteren slayt; karta veya butona dokununca haber açılır.
class NewsSlide extends StatelessWidget {
  const NewsSlide({super.key, required this.article});

  final NewsArticle article;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    void open() => context.push(AppRoutes.newsDetail(article.id));

    return GestureDetector(
      onTap: open,
      child: HeroSlide(
        imageAsset: article.imageAsset,
        topOverlayAlpha: 0.5,
        children: [
          Text(
            DateFormatter.long(article.publishedAt),
            style: textTheme.bodySmall?.copyWith(color: AppColors.white),
          ),
          const SizedBox(height: AppSpacing.sm),
          Flexible(
            child: Text(
              article.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleLarge?.copyWith(color: AppColors.white),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: open,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.textPrimary,
            ),
            child: const Text('Haberi Oku'),
          ),
        ],
      ),
    );
  }
}
