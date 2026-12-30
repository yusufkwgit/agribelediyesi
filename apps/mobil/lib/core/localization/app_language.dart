import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'kurmanji.dart';

/// Uygulamanın dilleri. Ekranlardaki Türkçe metin aynı zamanda çevirinin
/// anahtarıdır; karşılığı olmayan metin Türkçe görünür.
enum AppLanguage {
  turkish('tr', 'Türkçe'),
  kurmanji('ku', 'Kurmancî');

  const AppLanguage(this.code, this.label);

  final String code;

  /// Dilin kendi adı; çevrilmez.
  final String label;

  Locale get locale => Locale(code);

  static AppLanguage fromCode(String? code) => values.firstWhere(
        (language) => language.code == code,
        orElse: () => turkish,
      );

  /// [text] içindeki `{ad}` alanları [args] değerleriyle doldurulur.
  String tr(String text, [Map<String, Object> args = const {}]) {
    String result = this == kurmanji ? kurmanjiTexts[text] ?? text : text;
    for (final MapEntry<String, Object> arg in args.entries) {
      result = result.replaceAll('{${arg.key}}', '${arg.value}');
    }
    return result;
  }

  /// Örnek: `09 Aralık 2026`
  String date(DateTime date) => this == kurmanji
      ? DateFormatter.long(date, months: kurmanjiMonths)
      : DateFormatter.long(date);

  /// Örnek: `09 Aralık 2026 · 14:00`
  String dateTime(DateTime value) =>
      '${date(value)} · ${DateFormatter.time(value)}';
}

extension AppLanguageContext on BuildContext {
  /// Seçili dil. Bekleyen bir işlemden sonra kullanılacaksa önce okunur.
  AppLanguage get language =>
      AppLanguage.fromCode(Localizations.maybeLocaleOf(this)?.languageCode);

  String tr(String text, [Map<String, Object> args = const {}]) =>
      language.tr(text, args);
}

/// Seçili dili tutar ve cihazda saklar.
class LanguageProvider extends ChangeNotifier {
  LanguageProvider({AppLanguage initial = AppLanguage.turkish})
      : _language = initial;

  static const String _key = 'app_language';

  AppLanguage _language;

  AppLanguage get language => _language;

  /// Cihazda saklanan dil; seçilmemişse veya okunamazsa Türkçe.
  static Future<AppLanguage> readSaved() async {
    try {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      return AppLanguage.fromCode(preferences.getString(_key));
    } on Exception {
      return AppLanguage.turkish;
    }
  }

  Future<void> select(AppLanguage language) async {
    if (language == _language) return;
    _language = language;
    notifyListeners();
    try {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      await preferences.setString(_key, language.code);
    } on Exception {
      // Saklanamazsa seçim uygulama kapanana kadar geçerlidir.
    }
  }
}
