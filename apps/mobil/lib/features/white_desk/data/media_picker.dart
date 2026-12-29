import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

export 'package:image_picker/image_picker.dart' show ImageSource, XFile;

/// Talebe eklenecek fotoğraf ve videoyu cihazdan alır. Testlerde değiştirilir.
class MediaPicker {
  const MediaPicker();

  static const int maxPhotos = 5;
  static const int maxVideoBytes = 100 * 1024 * 1024;
  static const Duration _maxRecording = Duration(seconds: 30);

  // Mobil bağlantıda hızlı gönderilsin diye fotoğraflar küçültülür.
  static const double _maxSide = 1600;
  static const int _quality = 85;

  /// Kamera tek fotoğraf, galeri birden çok fotoğraf verir; vazgeçilirse liste
  /// boştur. Bazı cihazlar [limit] değerini uygulamaz.
  Future<List<Uint8List>> pickPhotos(
    ImageSource source, {
    required int limit,
  }) async {
    final ImagePicker picker = ImagePicker();
    final List<XFile> files;
    // Çoklu seçim en az 2 sınırını kabul eder.
    if (source == ImageSource.gallery && limit > 1) {
      files = await picker.pickMultiImage(
        maxWidth: _maxSide,
        maxHeight: _maxSide,
        imageQuality: _quality,
        limit: limit,
      );
    } else {
      final XFile? file = await picker.pickImage(
        source: source,
        maxWidth: _maxSide,
        maxHeight: _maxSide,
        imageQuality: _quality,
      );
      files = [if (file != null) file];
    }
    return [for (final XFile file in files) await file.readAsBytes()];
  }

  /// Vazgeçilirse `null` döner. Süre sınırı yalnızca yeni çekimde geçerlidir.
  Future<XFile?> pickVideo(ImageSource source) =>
      ImagePicker().pickVideo(source: source, maxDuration: _maxRecording);
}
