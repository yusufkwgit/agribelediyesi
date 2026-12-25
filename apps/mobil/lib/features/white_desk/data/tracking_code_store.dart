import 'package:shared_preferences/shared_preferences.dart';

/// Bu cihazdan gönderilen veya sorgulanan taleplerin takip kodları.
///
/// Talep içeriği ve iletişim bilgisi cihazda saklanmaz; her seferinde
/// belediyeden sorgulanır.
abstract interface class TrackingCodeStore {
  Future<List<String>> read();

  /// Kayıtlı kodu yeniden eklemek listeyi değiştirmez.
  Future<void> add(String code);
}

class DeviceTrackingCodeStore implements TrackingCodeStore {
  const DeviceTrackingCodeStore();

  static const String _key = 'white_desk_tracking_codes';

  @override
  Future<List<String>> read() async =>
      (await SharedPreferences.getInstance()).getStringList(_key) ?? const [];

  @override
  Future<void> add(String code) async {
    final List<String> codes = await read();
    if (codes.contains(code)) return;
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_key, [...codes, code]);
  }
}
