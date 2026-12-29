import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'theme_mode_store.dart';
import 'token_store.dart';

http.Client createHttpClient() => http.Client();

/// Telefonda dosya indirme sunulmaz; tablo bilgisayarda hazırlanır.
void Function(Uint8List bytes, String name)? get downloadFile => null;

TokenStore createTokenStore() => _SecureTokenStore();

ThemeModeStore createThemeModeStore() => _DeviceThemeModeStore();

/// Mobilde tek uygulama örneği olduğundan kilide gerek yoktur.
Future<T> runExclusive<T>(Future<T> Function() action) => action();

const FlutterSecureStorage _storage = FlutterSecureStorage(
  aOptions: AndroidOptions(encryptedSharedPreferences: true),
);

/// Gizli değildir; ek paket gerektirmesin diye token'la aynı yerde durur.
class _DeviceThemeModeStore implements ThemeModeStore {
  static const String _key = 'theme_mode';

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> write(String value) async {
    try {
      await _storage.write(key: _key, value: value);
    } on PlatformException {
      // Seçim bu oturumda yine geçerlidir.
    }
  }
}

class _SecureTokenStore implements TokenStore {
  static const String _key = 'refresh_token';

  @override
  bool get usesCookie => false;

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } on PlatformException {
      // Cihaz anahtarı değişmişse kayıt çözülemez; yeniden giriş istenir.
      await _storage.deleteAll();
      return null;
    }
  }

  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
