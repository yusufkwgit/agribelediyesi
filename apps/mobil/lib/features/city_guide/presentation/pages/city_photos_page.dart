import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/models/city_image.dart';
import '../../data/repositories/city_guide_repository.dart';
import '../providers/city_guide_provider.dart';
import '../widgets/city_image_tile.dart';

/// Eski Fotoğraflarla Ağrı: iki sütunlu fotoğraf galerisi.
class CityPhotosPage extends StatelessWidget {
  const CityPhotosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CityGuideProvider>(
      create: (context) => CityGuideProvider(
        cityGuideRepository: context.read<CityGuideRepository>(),
      )..load(),
      child: const _CityPhotosView(),
    );
  }
}

class _CityPhotosView extends StatelessWidget {
  const _CityPhotosView();

  static const int _columns = 2;

  @override
  Widget build(BuildContext context) {
    final CityGuideProvider provider = context.watch<CityGuideProvider>();
    final List<CityImage> photos = provider.data?.photos ?? const [];

    return ModulePage(
      title: 'Eski Fotoğraflarla Ağrı',
      subtitle: "Ağrı'yı Tanıyın",
      children: [
        if (photos.isEmpty)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: 'Henüz fotoğraf eklenmedi.',
            onRetry: provider.load,
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final double tileWidth =
                  (constraints.maxWidth - AppSpacing.md * (_columns - 1)) /
                      _columns;
              return Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.lg,
                children: [
                  for (final CityImage photo in photos)
                    SizedBox(
                      width: tileWidth,
                      child: CityImageTile(image: photo, aspectRatio: 1),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}
