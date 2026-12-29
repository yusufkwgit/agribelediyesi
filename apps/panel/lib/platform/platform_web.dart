import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;
import 'package:web/web.dart' as web;

import 'theme_mode_store.dart';
import 'token_store.dart';

/// API farklı bir adresteyken de oturum cookie'si gönderilir.
http.Client createHttpClient() => BrowserClient()..withCredentials = true;

/// Dosyayı tarayıcının indirilenlerine kaydeder.
void Function(Uint8List bytes, String name)? get downloadFile => _download;

void _download(Uint8List bytes, String name) {
  final String url = web.URL.createObjectURL(web.Blob([bytes.toJS].toJS));
  (web.document.createElement('a') as web.HTMLAnchorElement)
    ..href = url
    ..download = name
    ..click();
  web.URL.revokeObjectURL(url);
}

TokenStore createTokenStore() => _CookieTokenStore();

ThemeModeStore createThemeModeStore() => _BrowserThemeModeStore();

/// [action] aynı anda yalnızca bir sekmede çalışır.
///
/// Sekmeler aynı cookie'yi paylaşır. İki sekme aynı refresh token'ı birlikte
/// kullanırsa sunucu bunu çalınmış sayıp oturumu kapatır.
Future<T> runExclusive<T>(Future<T> Function() action) async {
  final Completer<T> result = Completer<T>();

  JSPromise<JSAny?> onGranted(web.Lock? _) {
    Future<JSAny?> run() async {
      try {
        result.complete(await action());
      } on Object catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      }
      return null;
    }

    return run().toJS;
  }

  web.window.navigator.locks.request('agri-oturum', onGranted.toJS);
  return result.future;
}

/// Tarayıcı site verisini engelliyorsa `localStorage` erişimi hata fırlatır.
class _BrowserThemeModeStore implements ThemeModeStore {
  static const String _key = 'agri-gorunum';

  @override
  Future<String?> read() async {
    try {
      return web.window.localStorage.getItem(_key);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(String value) async {
    try {
      web.window.localStorage.setItem(_key, value);
    } on Object {
      // Seçim bu oturumda yine geçerlidir.
    }
  }
}

class _CookieTokenStore implements TokenStore {
  @override
  bool get usesCookie => true;

  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String token) async {}

  @override
  Future<void> clear() async {}
}
