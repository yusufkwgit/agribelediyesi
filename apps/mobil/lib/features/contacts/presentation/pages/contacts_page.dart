import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/contacts_content.dart';
import '../../data/models/contact_entry.dart';
import '../widgets/contact_tile.dart';
import '../widgets/hotline_card.dart';

/// Önemli Telefonlar ekranı. İçerik sabittir, bu yüzden provider kullanmaz.
class ContactsPage extends StatelessWidget {
  const ContactsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ModulePage(
      title: 'Önemli Telefonlar',
      subtitle: 'Hızlı İletişim Rehberi',
      children: [
        const SectionHeader(title: '7/24 Acil Belediye Hatları'),
        const SizedBox(height: AppSpacing.md),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (int index, ContactEntry contact)
                  in ContactsContent.municipalHotlines.indexed) ...[
                if (index > 0) const SizedBox(width: AppSpacing.md),
                Expanded(child: HotlineCard(contact: contact)),
              ],
            ],
          ),
        ),
        ..._section('Belediye Birimleri', ContactsContent.departments),
        ..._section('Acil & Kamu Hatları', ContactsContent.publicServices),
      ],
    );
  }

  List<Widget> _section(String title, List<ContactEntry> contacts) => [
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(title: title),
        for (final ContactEntry contact in contacts) ...[
          const SizedBox(height: AppSpacing.sm),
          ContactTile(contact: contact),
        ],
      ];
}
