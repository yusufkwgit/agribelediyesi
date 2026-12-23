import 'package:flutter/services.dart';

/// Ekran parlaklığını uygulama penceresi için geçici olarak değiştirir.
///
/// Android'de `MainActivity` içindeki kanal kullanılır. Kanal bulunmayan
/// platformlarda (testler, web, masaüstü) çağrılar sessizce yok sayılır.
abstract final class ScreenBrightness {
  static const MethodChannel channel =
      MethodChannel('agri_belediyesi/screen_brightness');

  /// Parlaklığı %100 yapar; önceki değer yerel tarafta saklanır.
  static Future<void> setMax() => _invoke('setMax');

  /// [setMax] öncesindeki parlaklığa döner.
  static Future<void> restore() => _invoke('restore');

  static Future<void> _invoke(String method) async {
    try {
      await channel.invokeMethod<void>(method);
    } on MissingPluginException {
      // Bu platformda parlaklık kontrolü yok.
    } on PlatformException {
      // Parlaklık ayarlanamazsa QR yine gösterilir.
    }
  }
}
