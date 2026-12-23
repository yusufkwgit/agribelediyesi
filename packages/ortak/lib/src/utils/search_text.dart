/// Türkçe metinlerde büyük/küçük harf ve aksan duyarsız arama.
abstract final class SearchText {
  static const Map<String, String> _folded = {
    'İ': 'i',
    'I': 'i',
    'ı': 'i',
    'Ş': 's',
    'ş': 's',
    'Ğ': 'g',
    'ğ': 'g',
    'Ü': 'u',
    'ü': 'u',
    'Ö': 'o',
    'ö': 'o',
    'Ç': 'c',
    'ç': 'c',
  };

  static final RegExp _turkishLetters = RegExp('[${_folded.keys.join()}]');

  /// Örnek: `FIRAT Mahallesi` → `firat mahallesi`
  static String normalize(String text) => text
      .replaceAllMapped(_turkishLetters, (match) => _folded[match[0]]!)
      .toLowerCase()
      .trim();
}
