import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

/// Galeriden veya kameradan görsel alır; vazgeçilirse `null` döner. Testlerde
/// değiştirilir.
typedef ImagePick = Future<Uint8List?> Function(ImageSource source);

Future<Uint8List?> pickImageFromDevice(ImageSource source) async {
  // Yüklemeyi hızlandırmak için küçültülür; son boyutu sunucu belirler.
  final XFile? file = await ImagePicker().pickImage(
    source: source,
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
    this.allowsCamera = false,
  });

  /// Seçili veya kayıtlı görsel.
  final ImageProvider? image;
  final ValueChanged<Uint8List> onPicked;
  final VoidCallback onRemoved;

  /// Telefon ve tablette fotoğraf çekme düğmesi de gösterilir.
  final bool allowsCamera;

  // Tarayıcıda da cihazın türünü verir; masaüstünde kamera uygulaması yoktur.
  static bool get _hasCamera => switch (defaultTargetPlatform) {
        TargetPlatform.android || TargetPlatform.iOS => true,
        _ => false,
      };

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final Uint8List? bytes = await context.read<ImagePick>()(source);
      if (bytes != null) onPicked(bytes);
    } on Exception {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            source == ImageSource.camera
                ? 'Kamera açılamadı. Fotoğrafı galeriden seçebilirsiniz.'
                : 'Görsel seçilemedi.',
          ),
        ),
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
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (allowsCamera && _hasCamera)
              OutlinedButton.icon(
                onPressed: () => _pick(context, ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Fotoğraf çek'),
              ),
            OutlinedButton.icon(
              onPressed: () => _pick(context, ImageSource.gallery),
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
