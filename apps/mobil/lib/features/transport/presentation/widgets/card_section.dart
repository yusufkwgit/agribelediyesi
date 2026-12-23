import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/models/transport_card.dart';
import '../../data/repositories/transport_repository.dart';
import '../providers/card_lookup_provider.dart';
import 'card_balance.dart';
import 'card_transaction_tile.dart';
import 'sample_data_note.dart';

/// "Bakiye" sekmesi: kart numarasıyla bakiye ve hareket sorgulama.
class CardSection extends StatefulWidget {
  const CardSection({super.key});

  @override
  State<CardSection> createState() => _CardSectionState();
}

class _CardSectionState extends State<CardSection> {
  final TextEditingController _number = TextEditingController();

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<CardLookupProvider>().lookUp(_number.text);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final CardLookupProvider provider = context.watch<CardLookupProvider>();
    final TransportCard? card = provider.card;
    final String sampleNumber = TransportCard.formatNumber(
      MockTransportRepository.sampleCardNumber,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Bakiye Sorgula', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _number,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[0-9 ]')),
                ],
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: 'Kart numarası',
                  errorText: provider.errorMessage,
                  errorMaxLines: 2,
                  prefixIcon: const Icon(Icons.credit_card, size: 20),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text('Örnek kart: $sampleNumber', style: textTheme.bodySmall),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: provider.isLoading ? null : _submit,
                child: Text(
                  provider.isLoading ? 'Sorgulanıyor...' : 'Sorgula',
                ),
              ),
            ],
          ),
        ),
        if (card != null) ...[
          const SizedBox(height: AppSpacing.md),
          CardBalance(card: card),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: 'Son Hareketler'),
          const SizedBox(height: AppSpacing.sm),
          if (card.transactions.isEmpty)
            Text('Kart hareketi bulunmuyor.', style: textTheme.bodyMedium)
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (int index, CardTransaction item)
                      in card.transactions.indexed) ...[
                    if (index > 0) const Divider(),
                    CardTransactionTile(transaction: item),
                  ],
                ],
              ),
            ),
        ],
        const SampleDataNote(),
      ],
    );
  }
}
