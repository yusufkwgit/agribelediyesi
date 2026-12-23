import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/navigation_tile.dart';
import '../../../../shared/utils/external_launcher.dart';
import '../../../../shared/utils/phone_launcher.dart';
import '../../data/models/search_result.dart';

/// Arama sonucu satırı: uygulama içi sayfayı açar, telefonu arar ya da
/// resmi siteyi tarayıcıda açar.
class SearchResultTile extends StatelessWidget {
  const SearchResultTile({super.key, required this.result});

  final SearchResult result;

  void _open(BuildContext context) {
    FocusScope.of(context).unfocus();
    final String? route = result.route;
    final String? phone = result.phone;
    final Uri? uri = result.externalUri;
    if (route != null) {
      context.push(route);
    } else if (phone != null) {
      PhoneLauncher.call(context, phone);
    } else if (uri != null) {
      ExternalLauncher.open(
        context,
        uri,
        errorMessage: '${result.title} sayfası açılamadı.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return NavigationTile(
      icon: result.displayIcon,
      title: result.title,
      subtitle: result.subtitle,
      onTap: () => _open(context),
    );
  }
}
