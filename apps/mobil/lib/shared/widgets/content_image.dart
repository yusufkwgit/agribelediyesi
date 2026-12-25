import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

/// İçerik görseli. Yüklenirken ve açılamazsa düz zemin gösterir.
class ContentImage extends StatelessWidget {
  const ContentImage({super.key, required this.image});

  final ImageProvider image;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.palette.surfaceHigh,
      child: Image(
        image: image,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, __, ___) => const SizedBox.expand(),
      ),
    );
  }
}
