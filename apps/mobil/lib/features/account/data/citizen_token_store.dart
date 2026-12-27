import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Oturumu sürdüren refresh token'ın cihazda saklandığı yer.
abstract interface class CitizenTokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

/// Token'ı cihazın güvenli alanında şifreli saklar.
class SecureTokenStore implements CitizenTokenStore {
  const SecureTokenStore();

  static const String _key = 'citizen_refresh_token';
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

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
  Future<void> write(String token) async {
    try {
      await _storage.write(key: _key, value: token);
    } on PlatformException {
      // Oturum yine açılır; uygulama kapanınca yeniden giriş gerekir.
      return;
    }
  }

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

/// Testlerde kullanılır; uygulama kapanınca token kaybolur.
class MemoryTokenStore implements CitizenTokenStore {
  MemoryTokenStore([this.token]);

  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;

  @override
  Future<void> clear() async => token = null;
}
