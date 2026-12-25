import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

export 'package:image_picker/image_picker.dart' show ImageSource;

/// Kameradan veya galeriden fotoğraf alır; vazgeçilirse `null` döner.
/// Testlerde değiştirilir.
typedef PhotoPick = Future<Uint8List?> Function(ImageSource source);

Future<Uint8List?> pickPhotoFromDevice(ImageSource source) async {
  // Mobil bağlantıda hızlı gönderilsin diye küçültülür.
  final XFile? file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 85,
  );
  return file?.readAsBytes();
}
