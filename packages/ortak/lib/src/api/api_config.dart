import 'package:flutter/foundation.dart';

/// API adresi `--dart-define=API_URL=https://...` ile verilir.
abstract final class ApiConfig {
  static const String _definedUrl = String.fromEnvironment('API_URL');

  static Uri get baseUrl {
    if (_definedUrl.isNotEmpty) return Uri.parse(_definedUrl);
    if (kReleaseMode) {
      throw StateError('Yayın derlemesinde API_URL verilmelidir.');
    }
    // Android emülatörü bilgisayarın localhost'una 10.0.2.2 ile ulaşır.
    final bool isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return Uri.parse('http://${isAndroid ? '10.0.2.2' : 'localhost'}:5099');
  }
}
