import 'package:flutter/widgets.dart';

/// Rehberdeki telefon kaydı.
class ContactEntry {
  const ContactEntry({
    required this.title,
    required this.phone,
    required this.icon,
    this.subtitle,
    this.isHighlighted = false,
  });

  final String title;
  final String phone;
  final IconData icon;
  final String? subtitle;

  /// Dolu renkle öne çıkarılan kayıt (Beyaz Masa, 112).
  final bool isHighlighted;
}
