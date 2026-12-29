/// Görünüm seçiminin cihazda saklandığı yer. Saklanamazsa hata vermez; seçim
/// yalnızca o oturumda geçerli olur.
abstract interface class ThemeModeStore {
  Future<String?> read();
  Future<void> write(String value);
}
