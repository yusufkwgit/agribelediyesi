import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/widgets/module_page.dart';

/// KVKK aydınlatma metni. Yayından önce belediyenin onayladığı metinle
/// değiştirilmelidir.
class PrivacyNoticePage extends StatelessWidget {
  const PrivacyNoticePage({super.key});

  static const List<(String, String)> _sections = [
    (
      'Veri sorumlusu',
      'Kişisel verileriniz, veri sorumlusu olan Ağrı Belediyesi tarafından '
          'işlenir.',
    ),
    (
      'İşlenen veriler',
      'Hesap için adınız, soyadınız ve e-posta adresiniz. Şifreniz okunamayacak '
          'biçimde saklanır. Beyaz Masa talebi gönderirseniz telefonunuz, '
          'talebinizin içeriği, eklediğiniz fotoğraf ve video. Video, '
          'çekildiği yerin konumunu içerebilir.',
    ),
    (
      'Amaç',
      'Hesabınızı açmak ve korumak, taleplerinizi hesabınızda göstermek ve '
          'sonuçlandırmak.',
    ),
    (
      'Saklama',
      'Hesap bilgileriniz, siz hesabınızı silene kadar saklanır. Gönderilmiş '
          'talepler belediye kaydı olarak kalır.',
    ),
    (
      'Haklarınız',
      'Kanunun 11. maddesine göre verilerinizin işlenip işlenmediğini öğrenme, '
          'düzeltilmesini veya silinmesini isteme haklarınız vardır. Başvurunuzu '
          'belediyeye iletebilirsiniz.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return ModulePage(
      title: 'KVKK Aydınlatma Metni',
      fallbackRoute: AppRoutes.register,
      children: [
        AppCard(
          color: context.palette.surfaceLow,
          child: Text(
            'TASLAK: Bu metin henüz belediye tarafından onaylanmadı.',
            style: textTheme.titleMedium,
          ),
        ),
        for (final (String title, String body) in _sections) ...[
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(title: title),
          const SizedBox(height: AppSpacing.sm),
          Text(body, style: textTheme.bodyMedium),
        ],
      ],
    );
  }
}
