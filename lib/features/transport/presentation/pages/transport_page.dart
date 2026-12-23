import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/repositories/transport_repository.dart';
import '../providers/card_lookup_provider.dart';
import '../providers/transport_provider.dart';
import '../widgets/card_section.dart';
import '../widgets/lines_section.dart';
import '../widgets/timetable_section.dart';

/// Otobüs Güzergahları ekranı: hatlar, sefer saatleri ve kart bakiyesi.
class TransportPage extends StatelessWidget {
  const TransportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<TransportProvider>(
          create: (context) => TransportProvider(
            transportRepository: context.read<TransportRepository>(),
          )..load(),
        ),
        ChangeNotifierProvider<CardLookupProvider>(
          create: (context) => CardLookupProvider(
            transportRepository: context.read<TransportRepository>(),
          ),
        ),
      ],
      child: const _TransportView(),
    );
  }
}

class _TransportView extends StatefulWidget {
  const _TransportView();

  @override
  State<_TransportView> createState() => _TransportViewState();
}

class _TransportViewState extends State<_TransportView>
    with SingleTickerProviderStateMixin {
  static const List<(String, Widget)> _sections = [
    ('Hatlar & Güzergah', LinesSection()),
    ('Sefer Saatleri', TimetableSection()),
    ('Bakiye', CardSection()),
  ];

  late final TabController _tabs = TabController(
    length: _sections.length,
    vsync: this,
  );

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ModulePage(
      title: 'Otobüs Güzergahları',
      fallbackRoute: AppRoutes.home,
      onRefresh: context.read<TransportProvider>().load,
      children: [
        TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          labelColor: context.palette.brandText,
          unselectedLabelColor: context.palette.textSecondary,
          labelStyle: AppTextStyles.labelLarge,
          unselectedLabelStyle: AppTextStyles.labelLarge,
          indicatorColor: context.palette.accent,
          indicatorSize: TabBarIndicatorSize.label,
          dividerColor: context.palette.border,
          onTap: (_) => FocusScope.of(context).unfocus(),
          tabs: [for (final (String label, _) in _sections) Tab(text: label)],
        ),
        const SizedBox(height: AppSpacing.lg),
        // Sekme değişince arama metni ve kart sorgusu korunur.
        AnimatedBuilder(
          animation: _tabs,
          builder: (context, _) => Column(
            children: [
              for (final (int index, (_, Widget section)) in _sections.indexed)
                Visibility(
                  visible: index == _tabs.index,
                  maintainState: true,
                  child: section,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
