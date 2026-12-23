import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/utils/date_formatter.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/models/citizen_request.dart';
import '../providers/white_desk_provider.dart';
import '../widgets/prototype_notice.dart';

/// Talebin takip numarası, aşaması ve içeriği.
class RequestDetailPage extends StatelessWidget {
  const RequestDetailPage({super.key, required this.trackingNumber});

  final String trackingNumber;

  @override
  Widget build(BuildContext context) {
    final WhiteDeskProvider provider = context.watch<WhiteDeskProvider>();
    final CitizenRequest? request =
        provider.findByTrackingNumber(trackingNumber);

    return ModulePage(
      title: 'Talep Detayı',
      subtitle: trackingNumber,
      fallbackRoute: AppRoutes.whiteDesk,
      onRefresh: provider.load,
      children: [
        const PrototypeNotice(),
        const SizedBox(height: AppSpacing.lg),
        if (request == null)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: 'Bu numaraya ait talep bulunamadı.',
            onRetry: provider.load,
          )
        else ...[
          const SectionHeader(title: 'Durum'),
          const SizedBox(height: AppSpacing.md),
          _StatusSteps(current: request.status),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: 'Talep Bilgileri'),
          const SizedBox(height: AppSpacing.md),
          _DetailsCard(request: request),
        ],
      ],
    );
  }
}

class _StatusSteps extends StatelessWidget {
  const _StatusSteps({required this.current});

  final RequestStatus current;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        children: [
          for (final RequestStatus status in RequestStatus.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Icon(
                    status.index <= current.index
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: status.index <= current.index
                        ? context.palette.accent
                        : context.palette.outline,
                    semanticLabel: status.index <= current.index
                        ? 'Tamamlandı'
                        : 'Bekliyor',
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      status.label,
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
    final RequestDetails details = request.details;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (int index, (String label, String value)) in [
            ('Konu', details.category.label),
            (
              'Tarih',
              '${DateFormatter.long(request.createdAt)} · '
                  '${DateFormatter.time(request.createdAt)}',
            ),
            ('Mahalle', details.neighborhood),
            ('Adres tarifi', details.address),
            ('Açıklama', details.description),
            ('Ad soyad', details.fullName),
            ('Telefon', details.phone),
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
