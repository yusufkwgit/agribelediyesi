import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/photo_picker.dart';

/// Kamera ve galeri düğmeleri; fotoğraf seçilince önizlemesi.
class PhotoField extends StatelessWidget {
  const PhotoField({super.key, required this.photo, required this.onChanged});

  final Uint8List? photo;
  final ValueChanged<Uint8List?> onChanged;

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final Uint8List? bytes = await context.read<PhotoPick>()(source);
      if (bytes != null && context.mounted) onChanged(bytes);
    } on Exception {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            source == ImageSource.camera
                ? 'Kamera açılamadı. Fotoğrafı galeriden ekleyebilirsiniz.'
                : 'Fotoğraf eklenemedi.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final Uint8List? photo = this.photo;
    if (photo != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Image.memory(
              photo,
              height: 180,
              fit: BoxFit.cover,
              semanticLabel: 'Eklenen fotoğraf',
              errorBuilder: (_, __, ___) => const SizedBox(
                height: 48,
                child: Center(child: Text('Önizleme gösterilemiyor.')),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () => onChanged(null),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Fotoğrafı kaldır'),
          ),
        ],
      );
    }

    return Row(
      children: [
        for (final (
              int index,
              (ImageSource source, IconData icon, String label)
            ) in const [
          (ImageSource.camera, Icons.photo_camera_outlined, 'Kamera'),
          (ImageSource.gallery, Icons.photo_library_outlined, 'Galeri'),
        ].indexed) ...[
          if (index > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _pick(context, source),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
              icon: Icon(icon),
              label: Text(label),
            ),
          ),
        ],
      ],
    );
  }
}
