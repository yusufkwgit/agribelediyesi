import 'dart:async';

import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/widgets/module_page.dart';
import '../providers/white_desk_provider.dart';
import '../widgets/request_photos.dart';
import '../widgets/request_rating.dart';

/// Talebin takip kodu, durumu ve belediyenin yanıtı.
///
/// Sayfa açıkken durum belediyeden düzenli olarak yeniden sorgulanır.
class RequestDetailPage extends StatefulWidget {
  const RequestDetailPage({super.key, required this.trackingCode});

  final String trackingCode;

  @override
  State<RequestDetailPage> createState() => _RequestDetailPageState();
}

class _RequestDetailPageState extends State<RequestDetailPage> {
  static const Duration _refreshInterval = Duration(seconds: 30);

  late final Timer _timer;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_refreshInterval, (_) {
      // Arka planda boşuna istek gönderilmez.
      final AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
      if (state == null || state == AppLifecycleState.resumed) _refresh();
    });
    // İlk sorgu dinleyicileri çizim sırasında uyarmasın.
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    String? error;
    try {
      await context.read<WhiteDeskProvider>().refresh(widget.trackingCode);
    } on ApiException catch (exception) {
      error = exception.message;
    }
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final CitizenRequest? request =
        context.watch<WhiteDeskProvider>().findByCode(widget.trackingCode);

    return ModulePage(
      title: context.tr('Talep Detayı'),
      subtitle: context.tr('Beyaz Masa'),
      fallbackRoute: AppRoutes.whiteDesk,
      onRefresh: _refresh,
      children: [
        if (_error != null || request == null) ...[
          ListStatus(
            isLoading: _isLoading,
            errorMessage: _error,
            emptyMessage: context.tr('Bu koda ait talep bulunamadı.'),
            onRetry: _refresh,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (request != null) ...[
          _TrackingCodeCard(code: request.trackingCode),
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(title: context.tr('Durum')),
          const SizedBox(height: AppSpacing.md),
          _StatusSteps(current: request.status),
          if (request.reply case final String reply) ...[
            const SizedBox(height: AppSpacing.xl),
            SectionHeader(title: context.tr('Belediyenin Yanıtı')),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  reply,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ),
          ],
          if (request.photoIds.isNotEmpty || request.afterPhotoId != null) ...[
            const SizedBox(height: AppSpacing.xl),
            RequestPhotos(request: request),
          ],
          if (request.canRate || request.rating != null) ...[
            const SizedBox(height: AppSpacing.xl),
            SectionHeader(title: context.tr('Değerlendirme')),
            const SizedBox(height: AppSpacing.md),
            RequestRating(request: request),
          ],
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(title: context.tr('Talep Bilgileri')),
          const SizedBox(height: AppSpacing.md),
          _DetailsCard(request: request),
        ],
      ],
    );
  }
}

class _TrackingCodeCard extends StatelessWidget {
  const _TrackingCodeCard({required this.code});

  final String code;

  Future<void> _copy(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final AppLanguage language = context.language;
    await Clipboard.setData(ClipboardData(text: code));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
          SnackBar(content: Text(language.tr('Takip kodu kopyalandı.'))));
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('Takip kodu'), style: textTheme.bodySmall),
                Text(code, style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.tr(
                      'Talebinizi başka bir cihazdan bu kodla sorgulayabilirsiniz. '
                      'Kodu başkalarıyla paylaşmayın.'),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: context.tr('Kodu kopyala'),
            onPressed: () => _copy(context),
            icon: const Icon(Icons.copy),
          ),
        ],
      ),
    );
  }
}

class _StatusSteps extends StatelessWidget {
  const _StatusSteps({required this.current});

  final RequestStatus current;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;
    final bool isRejected = current == RequestStatus.reddedildi;
    final List<RequestStatus> steps = [
      RequestStatus.alindi,
      RequestStatus.inceleniyor,
      if (isRejected) RequestStatus.reddedildi else RequestStatus.cozuldu,
    ];

    return AppCard(
      child: Column(
        children: [
          for (final RequestStatus status in steps)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  if (status == RequestStatus.reddedildi)
                    Icon(Icons.cancel, color: palette.warning)
                  else if (status.index <= current.index)
                    Icon(
                      Icons.check_circle,
                      color: palette.accent,
                      semanticLabel: context.tr('Tamamlandı'),
                    )
                  else
                    Icon(
                      Icons.radio_button_unchecked,
                      color: palette.outline,
                      semanticLabel: context.tr('Bekliyor'),
                    ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      context.tr(status.label),
                      style: status == current
                          ? textTheme.titleMedium
                          : textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.request});

  final CitizenRequest request;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (int index, (String label, String value)) in [
            (context.tr('Konu'), context.tr(request.category.label)),
            (
              context.tr('Gönderilme'),
              context.language.dateTime(request.createdAt)
            ),
            (
              context.tr('Son güncelleme'),
              context.language.dateTime(request.updatedAt)
            ),
            (context.tr('Mahalle'), context.tr(request.neighborhood)),
            (context.tr('Açıklama'), request.description),
          ].indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.md),
            Text(label, style: textTheme.bodySmall),
            Text(value, style: textTheme.bodyLarge),
          ],
        ],
      ),
    );
  }
}
