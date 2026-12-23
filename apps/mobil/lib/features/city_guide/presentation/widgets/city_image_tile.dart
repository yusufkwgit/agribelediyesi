import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/city_image.dart';

/// Açıklamalı görsel. Dokununca yakınlaştırılabilir tam ekran açılır.
class CityImageTile extends StatelessWidget {
  const CityImageTile({super.key, required this.image, this.aspectRatio});

  final CityImage image;

  /// Verilmezse görsel kırpılmadan kendi oranıyla gösterilir.
  final double? aspectRatio;

  @override
  Widget build(BuildContext context) {
    final double? ratio = aspectRatio;
    final Widget picture = Image.asset(
      image.asset,
      fit: BoxFit.cover,
      width: double.infinity,
      excludeFromSemantics: true,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: '${image.caption}, büyüt',
          child: GestureDetector(
            onTap: () => showDialog<void>(
              context: context,
              builder: (context) => _CityImageViewer(image: image),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: ratio == null
                  ? picture
                  : AspectRatio(aspectRatio: ratio, child: picture),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(image.caption, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _CityImageViewer extends StatelessWidget {
  const _CityImageViewer({required this.image});

  final CityImage image;

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: AppColors.navyDark,
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              maxScale: 5,
              child: Image.asset(image.asset, semanticLabel: image.caption),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: 'Kapat',
                color: AppColors.white,
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
