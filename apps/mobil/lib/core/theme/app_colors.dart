import 'package:flutter/material.dart';

/// Ağrı Belediyesi kurumsal renk paleti.
///
/// Uygulamadaki tüm renkler buradan okunur; widget'lar içinde sabit renk
/// (hex) kullanılmaz. Ana renkler lacivert/mavi, beyaz ve açık gri tonlarıdır.
abstract final class AppColors {
  // Kurumsal ana renkler
  static const Color navy = Color(0xFF0D2B55);
  static const Color navyDark = Color(0xFF081D3B);
  static const Color blue = Color(0xFF146C94);
  static const Color skyBlue = Color(0xFF56B5E1);
  static const Color blueContainer = Color(0xFFE8F6FC);

  // Yüzeyler (beyaz ve açık gri)
  static const Color white = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF7F9FC);
  static const Color surfaceLow = Color(0xFFEFF3F8);
  static const Color surfaceHigh = Color(0xFFE2E8F0);
  static const Color border = Color(0xFFE2E8F0);

  // Metin
  static const Color textPrimary = Color(0xFF252B36);
  static const Color textSecondary = Color(0xFF5A6475);
  static const Color outline = Color(0xFF64748B);

  // Durum renkleri
  static const Color error = Color(0xFFC41E1D);
  static const Color errorContainer = Color(0xFFFEE2E2);
  static const Color success = Color(0xFF1E6F50);
  static const Color warning = Color(0xFF9A5B13);

  /// Görsel üzerindeki metinlerin okunabilmesi için kullanılan koyu katman.
  static const Color heroOverlay = Color(0xFF0A1F3D);

  // Koyu tema: lacivert-mavi paletin koyu tonları
  static const Color darkBackground = Color(0xFF07152B);
  static const Color darkSurface = Color(0xFF0E2140);
  static const Color darkSurfaceLow = Color(0xFF132A4D);
  static const Color darkSurfaceHigh = Color(0xFF1A3560);
  static const Color darkBorder = Color(0xFF223D66);
  static const Color darkTextPrimary = Color(0xFFE7EEF8);
  static const Color darkTextSecondary = Color(0xFFA5B4CB);
  static const Color darkOutline = Color(0xFF7D8FAA);

  /// Koyu zeminde lacivert yerine kullanılan açık lacivert (başlık, seçim).
  static const Color navyLight = Color(0xFFB4CFF0);

  /// Koyu zeminde okunabilen mavi (ikon, bağlantı).
  static const Color blueLight = Color(0xFF7FC6EA);
  static const Color darkBlueContainer = Color(0xFF123A5C);
  static const Color darkWarning = Color(0xFFE5A660);
  static const Color darkSuccess = Color(0xFF5BC79A);
  static const Color darkError = Color(0xFFF08A89);
  static const Color darkErrorContainer = Color(0xFF4A1A1E);
}
