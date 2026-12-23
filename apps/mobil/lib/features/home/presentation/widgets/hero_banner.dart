import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../news/data/models/news_article.dart';
import '../providers/home_provider.dart';
import 'hero_slide.dart';

/// Ana sayfanın otomatik kayan banner'ı: "Beyaz Masa" kartı, belediye
/// başkanı ve son haberler.
class HeroBanner extends StatefulWidget {
  const HeroBanner({super.key});

  /// Slaytların otomatik geçiş aralığı.
  static const Duration autoPlayInterval = Duration(seconds: 4);

  static const Duration _transition = Duration(milliseconds: 400);

  @override
  State<HeroBanner> createState() => _HeroBannerState();
}

class _HeroBannerState extends State<HeroBanner> {
  /// Haberlerden önce gelen sabit slaytlar: Beyaz Masa ve Belediye Başkanı.
  static const int _fixedSlides = 2;

  // Sayfa saklanırsa ana sayfa listesinin kaydırma konumuyla aynı kayda
  // yazılır; bu yüzden keepPage kapalıdır.
  final PageController _controller = PageController(keepPage: false);
  Timer? _timer;
  int _page = 0;
  bool _canAutoPlay = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Başka sekme veya sayfa açıkken ya da cihazda animasyonlar kapalıyken /
    // ekran okuyucu etkinken slaytlar kendiliğinden ilerlemez.
    final bool canAutoPlay = TickerMode.of(context) &&
        !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.accessibleNavigationOf(context);
    if (canAutoPlay == _canAutoPlay) return;
    _canAutoPlay = canAutoPlay;
    canAutoPlay ? _startTimer() : _stopTimer();
  }

  @override
  void dispose() {
    _stopTimer();
    _controller.dispose();
    super.dispose();
  }

  void _startTimer() {
    _stopTimer();
    if (!_canAutoPlay) return;
    _timer = Timer.periodic(HeroBanner.autoPlayInterval, (_) {
      if (!_controller.hasClients) return;
      _controller.nextPage(
        duration: HeroBanner._transition,
        curve: Curves.easeInOut,
      );
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Widget build(BuildContext context) {
    final List<NewsArticle> news =
        context.select<HomeProvider, List<NewsArticle>>(
      (provider) => provider.latestNews,
    );
    final int slideCount = news.length + _fixedSlides;

    return Listener(
      // Parmak ekrandayken geçiş durur, bırakılınca süre baştan başlar.
      onPointerDown: (_) => _stopTimer(),
      onPointerUp: (_) => _startTimer(),
      onPointerCancel: (_) => _startTimer(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Stack(
          children: [
            // Yüksekliği ilk slaytın doğal boyu belirler; böylece dar ekran
            // ve büyük yazı boyutunda da içerik sığar.
            const ExcludeFocus(
              child: Visibility.maintain(
                visible: false,
                child: WhiteDeskSlide(),
              ),
            ),
            Positioned.fill(
              child: PageView.builder(
                controller: _controller,
                // Son slayttan ilkine kesintisiz geçmek için sayfa sayısı
                // sınırsızdır.
                itemCount: slideCount > 1 ? null : 1,
                onPageChanged: (page) => setState(() => _page = page),
                itemBuilder: (context, page) {
                  final int index = page % slideCount;
                  return switch (index) {
                    0 => const WhiteDeskSlide(),
                    1 => const MayorSlide(),
                    _ => NewsSlide(article: news[index - _fixedSlides]),
                  };
                },
              ),
            ),
            if (slideCount > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: 6,
                child: IgnorePointer(
                  child: _PageDots(
                    count: slideCount,
                    active: _page % slideCount,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Aktif slaytı uzun beyaz noktayla gösteren sayfa göstergesi.
class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.active});

  static const double _size = 6;

  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (int i = 0; i < count; i++)
          AnimatedContainer(
            key: ValueKey<String>('hero-dot-$i'),
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs / 2),
            width: i == active ? _size * 3 : _size,
            height: _size,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: i == active ? 1 : 0.5),
              borderRadius: BorderRadius.circular(_size / 2),
            ),
          ),
      ],
    );
  }
}
