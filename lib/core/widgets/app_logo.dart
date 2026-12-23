import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';

/// Daire içinde belediye logosu.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.white,
        border: Border.all(color: context.palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Transform.scale(
        scale: 1.25,
        child: Image.asset(
          AppAssets.logo,
          fit: BoxFit.cover,
          semanticLabel: '${AppConstants.appName} logosu',
        ),
      ),
    );
  }
}
