import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimens.dart';

/// Gösterilen ulaşım bilgilerinin gerçek olmadığını belirten not.
class SampleDataNote extends StatelessWidget {
  const SampleDataNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Text(
        'Örnek/simülasyon verisidir',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
