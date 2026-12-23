/// Türkçe sayı biçimlendirici.
abstract final class NumberFormatter {
  static final RegExp _groupBoundary = RegExp(r'(?<=\d)(?=(\d{3})+$)');

  /// Örnek: `12345` → `12.345`
  static String thousands(int value) =>
      value.toString().replaceAll(_groupBoundary, '.');

  /// Kuruş cinsinden pozitif tutarı yazar. Örnek: `123450` → `1.234,50 TL`
  static String lira(int kurus) => '${thousands(kurus ~/ 100)},'
      '${(kurus % 100).toString().padLeft(2, '0')} TL';
}
