import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../shared/utils/external_launcher.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/repositories/tender_repository.dart';

/// İhale ilanı detayı. İlan metni ve şartname belediye sitesinde açılır.
class TenderDetailPage extends StatefulWidget {
  const TenderDetailPage({super.key, required this.tenderId});

  final String tenderId;

  @override
  State<TenderDetailPage> createState() => _TenderDetailPageState();
}

class _TenderDetailPageState extends State<TenderDetailPage> {
  late Future<Tender?> _tender = _load();

  Future<Tender?> _load() =>
      context.read<TenderRepository>().findById(widget.tenderId);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Tender?>(
      future: _tender,
      builder: (context, snapshot) {
        final Tender? tender = snapshot.data;
        final bool done = snapshot.connectionState == ConnectionState.done;

        return ModulePage(
          title: 'İhale Detayı',
          fallbackRoute: AppRoutes.tenders,
          children: [
            if (tender != null && done)
              _TenderDetails(tender: tender)
            else
              ListStatus(
                isLoading: !done,
                errorMessage: done && snapshot.hasError
                    ? 'İhale ilanı yüklenemedi.'
                    : null,
                emptyMessage: 'Bu ihale ilanı yayında değil.',
                onRetry: () => setState(() {
                  _tender = _load();
                }),
              ),
          ],
        );
      },
    );
  }
}

class _TenderDetails extends StatelessWidget {
  const _TenderDetails({required this.tender});

  final Tender tender;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String? number = tender.number;
    final String? summary = tender.summary;
    final DateTime? tenderAt = tender.tenderAt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tender.title, style: textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              _InfoRow(
                label: 'Yayın tarihi',
                value: DateFormatter.long(tender.publishedAt),
              ),
              if (tenderAt != null)
                _InfoRow(
                  label: 'İhale tarihi',
                  value: DateFormatter.dateTime(tenderAt),
                ),
              if (number != null) _InfoRow(label: 'İhale no', value: number),
              if (summary != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(summary, style: textTheme.bodyLarge),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'İlanın tam metni, şartname ve başvuru koşulları resmi ilan '
          'sayfasında yer alır.',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          onPressed: () => ExternalLauncher.open(
            context,
            tender.officialUrl,
            errorMessage: 'İlan sayfası açılamadı.',
          ),
          icon: const Icon(Icons.open_in_new, size: 18),
          label: const Text('Resmi İlanı Aç'),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 96, child: Text(label, style: textTheme.bodySmall)),
          Expanded(child: Text(value, style: textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
