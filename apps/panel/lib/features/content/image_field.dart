import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

/// Cihazdan görsel seçer; vazgeçilirse `null` döner. Testlerde değiştirilir.
typedef ImagePick = Future<Uint8List?> Function();

Future<Uint8List?> pickImageFromDevice() async {
  // Yüklemeyi hızlandırmak için küçültülür; son boyutu sunucu belirler.
  final XFile? file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 2000,
    maxHeight: 2000,
    imageQuality: 90,
  );
  return file?.readAsBytes();
}

/// Görsel önizlemesi ile seçme ve kaldırma düğmeleri.
class ImageField extends StatelessWidget {
  const ImageField({
    super.key,
    required this.image,
    required this.onPicked,
    required this.onRemoved,
  });

  /// Seçili veya kayıtlı görsel.
  final ImageProvider? image;
  final ValueChanged<Uint8List> onPicked;
  final VoidCallback onRemoved;

  Future<void> _pick(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final Uint8List? bytes = await context.read<ImagePick>()();
      if (bytes != null) onPicked(bytes);
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text('Görsel seçilemedi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ImageProvider? image = this.image;
    final AppPalette palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (image != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AspectRatio(
                aspectRatio: 2,
                child: ColoredBox(
                  color: palette.surfaceHigh,
                  child: Image(
                    image: image,
                    fit: BoxFit.cover,
                    semanticLabel: 'Seçili görsel',
                    errorBuilder: (_, __, ___) =>
                        const Center(child: Text('Görsel açılamadı.')),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Wrap(
          spacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: () => _pick(context),
              icon: const Icon(Icons.image_outlined, size: 18),
              label: Text(image == null ? 'Görsel seç' : 'Görseli değiştir'),
            ),
            if (image != null)
              TextButton(
                onPressed: onRemoved,
                child: const Text('Görseli kaldır'),
              ),
          ],
        ),
      ],
    );
  }
}
