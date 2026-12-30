import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/localization/app_language.dart';
import '../../data/media_picker.dart';
import '../../data/repositories/white_desk_repository.dart';

void _showMessage(ScaffoldMessengerState messenger, String text) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// Eklenen fotoğraflar ve yer kaldıysa kamera ile galeri düğmeleri.
class PhotosField extends StatelessWidget {
  const PhotosField({
    super.key,
    required this.photos,
    required this.onChanged,
  });

  final List<Uint8List> photos;

  /// Gönderim sürerken `null`; ekleme ve kaldırma kapanır.
  final ValueChanged<List<Uint8List>>? onChanged;

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final AppLanguage language = context.language;
    final int room = MediaPicker.maxPhotos - photos.length;
    try {
      final List<Uint8List> picked =
          await context.read<MediaPicker>().pickPhotos(source, limit: room);
      if (picked.isEmpty || !context.mounted) return;
      onChanged?.call([...photos, ...picked.take(room)]);
      if (picked.length > room) {
        _showMessage(
          messenger,
          language.tr(
            'En fazla {sayi} fotoğraf eklenebilir. Fazlası alınmadı.',
            {'sayi': MediaPicker.maxPhotos},
          ),
        );
      }
    } on Exception {
      _showMessage(
        messenger,
        source == ImageSource.camera
            ? language
                .tr('Kamera açılamadı. Fotoğrafı galeriden ekleyebilirsiniz.')
            : language.tr('Fotoğraf eklenemedi.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ValueChanged<List<Uint8List>>? onChanged = this.onChanged;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (photos.isNotEmpty)
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (int index, Uint8List photo) in photos.indexed)
                _Thumbnail(
                  bytes: photo,
                  number: index + 1,
                  onRemove: onChanged == null
                      ? null
                      : () => onChanged([...photos]..removeAt(index)),
                ),
            ],
          ),
        if (photos.length < MediaPicker.maxPhotos) ...[
          if (photos.isNotEmpty) const SizedBox(height: AppSpacing.sm),
          _SourceButtons(
            camera: (Icons.photo_camera_outlined, context.tr('Kamera')),
            gallery: (Icons.photo_library_outlined, context.tr('Galeri')),
            onPressed:
                onChanged == null ? null : (source) => _pick(context, source),
          ),
        ],
      ],
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.bytes,
    required this.number,
    required this.onRemove,
  });

  static const double _size = 96;

  final Uint8List bytes;
  final int number;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: _size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Image.memory(
              bytes,
              fit: BoxFit.cover,
              cacheHeight:
                  (_size * MediaQuery.devicePixelRatioOf(context)).round(),
              semanticLabel: context.tr('{sira}. fotoğraf', {'sira': number}),
              errorBuilder: (_, __, ___) =>
                  const Center(child: Icon(Icons.image_outlined)),
            ),
          ),
          Align(
            alignment: Alignment.topRight,
            child: IconButton(
              tooltip: context.tr('{sira}. fotoğrafı kaldır', {'sira': number}),
              onPressed: onRemove,
              icon: const CircleAvatar(
                radius: 13,
                backgroundColor: Colors.black54,
                child: Icon(Icons.close, size: 18, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Eklenen video veya videoyu çekme ve seçme düğmeleri.
class VideoField extends StatelessWidget {
  const VideoField({super.key, required this.video, required this.onChanged});

  static const int _megabyte = 1024 * 1024;

  final RequestVideo? video;

  /// Gönderim sürerken `null`; ekleme ve kaldırma kapanır.
  final ValueChanged<RequestVideo?>? onChanged;

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final AppLanguage language = context.language;
    try {
      final XFile? file = await context.read<MediaPicker>().pickVideo(source);
      if (file == null) return;
      final int length = await file.length();
      if (length > MediaPicker.maxVideoBytes) {
        _showMessage(
          messenger,
          language.tr(
            'Video en fazla {sayi} MB olabilir. Daha kısa bir video seçin.',
            {'sayi': MediaPicker.maxVideoBytes ~/ _megabyte},
          ),
        );
        return;
      }
      if (context.mounted) onChanged?.call((file: file, length: length));
    } on Exception {
      _showMessage(
        messenger,
        source == ImageSource.camera
            ? language
                .tr('Kamera açılamadı. Videoyu galeriden ekleyebilirsiniz.')
            : language.tr('Video eklenemedi.'),
      );
    }
  }

  static String _size(int bytes) => bytes < _megabyte
      ? '1 MB’den küçük'
      : '${(bytes / _megabyte).toStringAsFixed(1).replaceAll('.', ',')} MB';

  @override
  Widget build(BuildContext context) {
    final RequestVideo? video = this.video;
    final ValueChanged<RequestVideo?>? onChanged = this.onChanged;
    if (video == null) {
      return _SourceButtons(
        camera: (Icons.videocam_outlined, context.tr('Video çek')),
        gallery: (Icons.video_library_outlined, context.tr('Video seç')),
        onPressed:
            onChanged == null ? null : (source) => _pick(context, source),
      );
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.movie_outlined),
      title: Text(context.tr('Video eklendi')),
      subtitle: Text(context.tr(_size(video.length))),
      trailing: IconButton(
        tooltip: context.tr('Videoyu kaldır'),
        onPressed: onChanged == null ? null : () => onChanged(null),
        icon: const Icon(Icons.delete_outline),
      ),
    );
  }
}

class _SourceButtons extends StatelessWidget {
  const _SourceButtons({
    required this.camera,
    required this.gallery,
    required this.onPressed,
  });

  final (IconData, String) camera;
  final (IconData, String) gallery;
  final ValueChanged<ImageSource>? onPressed;

  @override
  Widget build(BuildContext context) {
    Widget button(ImageSource source, (IconData, String) face) => Expanded(
          child: OutlinedButton.icon(
            onPressed: onPressed == null ? null : () => onPressed!(source),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
            icon: Icon(face.$1),
            label: Text(face.$2),
          ),
        );
    return Row(
      children: [
        button(ImageSource.camera, camera),
        const SizedBox(width: AppSpacing.sm),
        button(ImageSource.gallery, gallery),
      ],
    );
  }
}
