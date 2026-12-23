/// Refresh token'ın cihazda saklandığı yer.
abstract interface class TokenStore {
  /// `true` ise token'ı tarayıcı HttpOnly cookie'de tutar; uygulama göremez.
  bool get usesCookie;

  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}
