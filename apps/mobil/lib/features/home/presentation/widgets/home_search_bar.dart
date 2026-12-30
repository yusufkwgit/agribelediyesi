import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_search_bar.dart';

/// Hizmet, fatura veya duyuru arama çubuğu.
class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    return AppSearchBar(
      hintText: context.tr('Hizmet, fatura veya duyuru ara...'),
      // Boş gönderilirse sık arananlarla arama ekranı açılır.
      onSubmitted: (query) => context.push(AppRoutes.searchFor(query)),
    );
  }
}
