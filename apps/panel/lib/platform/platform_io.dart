import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'token_store.dart';

http.Client createHttpClient() => http.Client();

TokenStore createTokenStore() => _SecureTokenStore();

/// Mobilde tek uygulama örneği olduğundan kilide gerek yoktur.
Future<T> runExclusive<T>(Future<T> Function() action) => action();

class _SecureTokenStore implements TokenStore {
  static const String _key = 'refresh_token';
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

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
