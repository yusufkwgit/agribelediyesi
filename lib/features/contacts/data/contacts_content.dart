import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import 'models/contact_entry.dart';

/// Önemli Telefonlar ekranındaki sabit kayıtlar.
abstract final class ContactsContent {
  /// "7/24 Acil Belediye Hatları" kartları.
  static const List<ContactEntry> municipalHotlines = [
    ContactEntry(
      title: 'Beyaz Masa',
      subtitle: 'Talep & Şikayet',
      phone: AppConstants.whiteDeskPhone,
      icon: Icons.support_agent,
      isHighlighted: true,
    ),
    ContactEntry(
      title: 'Su Arıza',
      subtitle: 'Kesinti & Bakım',
      phone: AppConstants.waterFaultPhone,
      icon: Icons.water_drop_outlined,
    ),
  ];

  static const List<ContactEntry> departments = [
    ContactEntry(
      title: 'Belediye Santral',
      phone: AppConstants.switchboardPhoneDisplay,
      icon: Icons.call_outlined,
    ),
    ContactEntry(
      title: 'Kanalizasyon Amirliği',
      phone: '0472 215 13 31',
      icon: Icons.call_outlined,
    ),
    ContactEntry(
      title: 'Zabıta Müdürlüğü',
      phone: '0472 215 12 85',
      icon: Icons.call_outlined,
    ),
  ];

  static const List<ContactEntry> publicServices = [
    ContactEntry(
      title: 'Acil Çağrı Merkezi',
      phone: '112',
      icon: Icons.emergency,
      isHighlighted: true,
    ),
    ContactEntry(
      title: 'Elektrik Arıza',
      phone: '186',
      icon: Icons.bolt_outlined,
    ),
    ContactEntry(
      title: 'Doğalgaz Acil',
      phone: '187',
      icon: Icons.local_fire_department_outlined,
    ),
  ];
}
