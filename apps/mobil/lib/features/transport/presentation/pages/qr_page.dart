import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../shared/utils/screen_brightness.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/models/transport_card.dart';
import '../../data/repositories/transport_repository.dart';
import '../providers/card_lookup_provider.dart';
import '../widgets/qr_preview.dart';
import '../widgets/transport_card_summary.dart';

/// Alt menünün ortasındaki QR sekmesi: otobüste okutulacak kod ve kart özeti.
class QrPage extends StatelessWidget {
  const QrPage({super.key});

  /// Oturum açma gelene kadar kullanıcının kartı yerine örnek kart gösterilir.
  static const String _cardNumber = MockTransportRepository.sampleCardNumber;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CardLookupProvider>(
      create: (context) => CardLookupProvider(
        transportRepository: context.read<TransportRepository>(),
      )..lookUp(_cardNumber),
      child: const _BrightnessBoost(child: _QrView()),
    );
  }
}

/// QR görünür olduğu sürece ekran parlaklığını %100 yapar; ekrandan
/// çıkınca (başka sekme, üstte açılan sayfa veya sayfanın kapanması) eski
/// parlaklığa döner.
///
/// Alt menü sekmeleri açık kaldığından görünürlük [TickerMode] ile anlaşılır:
/// gizli sekmede ve üstü kapalı sayfada `false` olur.
class _BrightnessBoost extends StatefulWidget {
  const _BrightnessBoost({required this.child});

  final Widget child;

  @override
  State<_BrightnessBoost> createState() => _BrightnessBoostState();
}

class _BrightnessBoostState extends State<_BrightnessBoost> {
  bool _boosted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool visible = TickerMode.of(context);
    if (visible == _boosted) return;
    _boosted = visible;
    visible ? ScreenBrightness.setMax() : ScreenBrightness.restore();
  }

  @override
  void dispose() {
    if (_boosted) ScreenBrightness.restore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _QrView extends StatelessWidget {
  const _QrView();

  @override
  Widget build(BuildContext context) {
    final CardLookupProvider provider = context.watch<CardLookupProvider>();
    final TransportCard? card = provider.card;
    Future<void> load() => provider.lookUp(QrPage._cardNumber);

    return ModulePage(
      title: 'Ulaşım için QR Göster',
      subtitle: 'Otobüsteki okuyucuya okutun',
      fallbackRoute: AppRoutes.home,
      onRefresh: load,
      children: [
        const _QrCard(),
        const SizedBox(height: AppSpacing.md),
        if (card != null)
          TransportCardSummary(card: card)
        else
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: 'Kart bilgisi bulunmuyor.',
            onRetry: load,
          ),
        const SizedBox(height: AppSpacing.lg),
        const _ViewSwitch(),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Bu ekran arayüz prototipidir; bakiye ve QR verileri '
          'örnek/simülasyon amaçlıdır.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Temsili QR kodu ve altındaki bilgi şeridini içeren geniş beyaz kart.
class _QrCard extends StatelessWidget {
  const _QrCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child:
                Center(child: QrPreview(data: QrPage._cardNumber, size: 200)),
          ),
          Container(
            color: AppColors.blueContainer,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Text(
              'Örnek/simülasyon verisidir',
              textAlign: TextAlign.center,
              style: AppTextStyles.labelMedium.copyWith(color: AppColors.blue),
            ),
          ),
        ],
      ),
    );
  }
}

enum _TransportView { qr, lines }

/// QR ekranı ile otobüs hatları arasında geçiş. Hatlar ayrı sayfa olarak
/// açıldığından bu ekranda her zaman "QR Göster" seçilidir.
class _ViewSwitch extends StatelessWidget {
  const _ViewSwitch();

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return SegmentedButton<_TransportView>(
      segments: const [
        ButtonSegment(
          value: _TransportView.qr,
          icon: Icon(Icons.qr_code_2, size: 20),
          label: Text('QR Göster'),
        ),
        ButtonSegment(
          value: _TransportView.lines,
          icon: Icon(Icons.directions_bus_outlined, size: 20),
          label: Text('Otobüs Hatları'),
        ),
      ],
      selected: const {_TransportView.qr},
      showSelectedIcon: false,
      onSelectionChanged: (_) => context.push(AppRoutes.transport),
      style: SegmentedButton.styleFrom(
        backgroundColor: palette.surface,
        foregroundColor: palette.brandText,
        selectedBackgroundColor: palette.brand,
        selectedForegroundColor: palette.onBrand,
        side: BorderSide(color: palette.border),
        textStyle: AppTextStyles.labelLarge,
        minimumSize: const Size(0, 48),
      ),
    );
  }
}
