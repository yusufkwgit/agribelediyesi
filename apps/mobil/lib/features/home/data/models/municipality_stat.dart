import 'package:flutter/widgets.dart';

/// "Rakamlarla Belediyemiz" alanındaki tek bir sayı.
class MunicipalityStat {
  const MunicipalityStat({
    required this.value,
    required this.label,
    required this.icon,
  });

  final int value;
  final String label;
  final IconData icon;
}
