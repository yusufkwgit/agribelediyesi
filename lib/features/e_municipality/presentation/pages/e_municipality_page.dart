import 'package:flutter/material.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/info_bar.dart';
import '../../../../core/widgets/navigation_tile.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/utils/external_launcher.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/e_municipality_content.dart';
import '../../data/models/e_municipality_service.dart';

/// "E-Belediye" sayfası: resmi sitelerde açılan belediye hizmetleri. Giriş ve
/// ödeme bu sitelerde yapılır; uygulama kişisel bilgi istemez.
class EMunicipalityPage extends StatelessWidget {
  const EMunicipalityPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ModulePage(
      title: 'E-Belediye',
      subtitle: 'Vergi, su faturası ve borç işlemleri',
      fallbackRoute: AppRoutes.home,
      children: [
        const InfoBar(
          label: 'Resmi siteler tarayıcıda açılır',
          info: 'Giriş ve ödeme işlemleri ilgili sitede yapılır.',
        ),
        for (final EMunicipalityGroup group in EMunicipalityContent.groups) ...[
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(title: group.title),
          const SizedBox(height: AppSpacing.md),
          for (final EMunicipalityService service in group.services)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: NavigationTile(
                icon: service.icon,
                title: service.title,
                subtitle: service.portal.label,
                onTap: () => ExternalLauncher.open(
                  context,
                  service.uri,
                  errorMessage: '${service.title} sayfası açılamadı.',
                ),
              ),
            ),
        ],
      ],
    );
  }
}
