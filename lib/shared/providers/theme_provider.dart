import 'package:flutter/material.dart';

/// Açık / koyu tema seçimi.
///
/// Seçim yalnızca uygulama açıkken saklanır; kalıcı ayar için ileride bir
/// depolama katmanı eklenebilir.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({ThemeMode initialMode = ThemeMode.light})
      : _mode = initialMode;

  ThemeMode _mode;

  ThemeMode get mode => _mode;

  bool get isDark => _mode == ThemeMode.dark;

  void setDark(bool value) {
    final ThemeMode next = value ? ThemeMode.dark : ThemeMode.light;
    if (next == _mode) return;
    _mode = next;
    notifyListeners();
  }

  void toggle() => setDark(!isDark);
}
