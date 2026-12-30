import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/models/home_shortcut.dart';
import '../providers/home_provider.dart';

/// "E-Belediye İşlemleri" başlığı ve 3 sütunlu hizmet kartları.
class EServicesSection extends StatelessWidget {
  const EServicesSection({super.key});

  static const int _columns = 3;

  @override
  Widget build(BuildContext context) {
    final List<HomeShortcut> services = context.read<HomeProvider>().eServices;

    final List<Widget> rows = [];
    for (int i = 0; i < services.length; i += _columns) {
      final List<HomeShortcut> rowItems =
          services.skip(i).take(_columns).toList();
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int j = 0; j < _columns; j++) ...[
                if (j > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: j < rowItems.length
                      ? ServiceCard(service: rowItems[j])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: context.tr('E-Belediye İşlemleri'),
          actionLabel: context.tr('Tümünü Gör'),
          onAction: () => context.push(AppRoutes.eMunicipality),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          rows[i],
        ],
      ],
    );
  }
}

/// Tek bir e-belediye hizmet kartı. Dar olduğundan yalnızca adı yazar.
class ServiceCard extends StatelessWidget {
  const ServiceCard({super.key, required this.service});

  final HomeShortcut service;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      onTap: () => service.opensTab
          ? context.go(service.route)
          : context.push(service.route),
      child: Column(
        children: [
          IconBox(icon: service.icon),
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.tr(service.title),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ],
      ),
    );
  }
}
