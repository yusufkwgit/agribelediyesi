import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import '../../../core/localization/app_language.dart';

IconData roadIcon(RoadState state) => switch (state) {
      RoadState.closed => Icons.block,
      RoadState.working => Icons.engineering_outlined,
      RoadState.open => Icons.check_circle_outline,
    };

Color roadColor(RoadState state, AppPalette palette) => switch (state) {
      RoadState.closed => palette.error,
      RoadState.working => palette.warning,
      RoadState.open => palette.success,
    };

IconData noticeIcon(NoticeKind? kind) => switch (kind) {
      NoticeKind.waterCut => Icons.water_drop_outlined,
      NoticeKind.winter => Icons.ac_unit,
      null => Icons.info_outline,
    };

/// Örnek: `Tahmini bitiş: 30 Aralık 2026 · 18:00`
String noticeTiming(NeighborhoodNotice notice, AppLanguage language) {
  final DateTime now = TurkeyTime.now();
  if (now.isBefore(notice.startsAt)) {
    return language.tr(
      'Başlangıç: {zaman}',
      {'zaman': language.dateTime(notice.startsAt)},
    );
  }
  if (!now.isBefore(notice.endsAt)) {
    return language.tr('Tahmini bitiş saati geçti; sürüyor olabilir.');
  }
  final Map<String, Object> end = {'zaman': language.dateTime(notice.endsAt)};
  return notice.kind == NoticeKind.waterCut
      ? language.tr('Tahmini bitiş: {zaman}', end)
      : language.tr('Bitiş: {zaman}', end);
}
