import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// QR koda benzeyen temsili desen. Gerçek bir QR kodu üretmez ve okutulamaz;
/// aynı [data] için her zaman aynı desen çizilir.
class QrPreview extends StatelessWidget {
  const QrPreview({super.key, required this.data, this.size = 175});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Örnek QR biniş kodu',
      child: CustomPaint(
        size: Size.square(size),
        painter: _QrPreviewPainter(data),
      ),
    );
  }
}

class _QrPreviewPainter extends CustomPainter {
  const _QrPreviewPainter(this.data);

  static const int _modules = 25;
  static const int _finderSize = 7;

  final String data;

  @override
  void paint(Canvas canvas, Size size) {
    final double module = size.width / _modules;
    final Paint paint = Paint()
      ..color = AppColors.navy
      ..isAntiAlias = false;
    final Random random = Random(
      data.codeUnits.fold<int>(7, (seed, unit) => (seed * 31 + unit) % 1000003),
    );

    for (int row = 0; row < _modules; row++) {
      for (int column = 0; column < _modules; column++) {
        final bool isFilled =
            _finderModule(row, column) ?? random.nextInt(2) == 0;
        if (!isFilled) continue;
        canvas.drawRect(
          Rect.fromLTWH(column * module, row * module, module, module),
          paint,
        );
      }
    }
  }

  /// Üç köşedeki kare işaretler ve çevrelerindeki boşluk; bu alanların
  /// dışında `null` döner.
  static bool? _finderModule(int row, int column) {
    const int far = _modules - _finderSize;
    for (final (int top, int left) in const [(0, 0), (0, far), (far, 0)]) {
      // İşaretin merkezine uzaklık: 0-1 dolu, 2 boş, 3 dolu, 4 boş.
      final int distance =
          max((row - top - 3).abs(), (column - left - 3).abs());
      if (distance <= 4) return distance != 2 && distance != 4;
    }
    return null;
  }

  @override
  bool shouldRepaint(_QrPreviewPainter oldDelegate) => oldDelegate.data != data;
}
