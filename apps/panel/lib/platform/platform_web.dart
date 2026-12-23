import 'dart:async';
import 'dart:js_interop';

import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;
import 'package:web/web.dart' as web;

import 'token_store.dart';

/// API farklı bir adresteyken de oturum cookie'si gönderilir.
http.Client createHttpClient() => BrowserClient()..withCredentials = true;

TokenStore createTokenStore() => _CookieTokenStore();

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
