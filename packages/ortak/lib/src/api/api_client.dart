import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'api_exception.dart';

/// Formla gönderilen dosya. İstek yinelenirse baştan okunabilsin diye içeriği
/// [openRead] her çağrıldığında yeniden verir; video belleğe alınmaz.
typedef UploadFile = ({
  String field,
  String name,
  int length,
  Stream<List<int>> Function() openRead,
});

/// Dosyalarla birlikte gönderilen form.
class FormBody {
  const FormBody({required this.fields, this.files = const []});

  final Map<String, String> fields;
  final List<UploadFile> files;
}

/// JSON API istemcisi. Her başarısızlık [ApiException] olarak yansır.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 15),
    this.uploadTimeout = const Duration(minutes: 2),
    this.formTimeout = const Duration(minutes: 15),
  }) : _http = httpClient ?? http.Client();

  final Uri baseUrl;
  final Duration timeout;

  /// Fotoğraf gibi büyük gövdelerde [timeout] yerine geçer.
  final Duration uploadTimeout;

  /// Yavaş mobil bağlantıda video yüklemek dakikalar sürebilir.
  final Duration formTimeout;
  static const int _largeBodyBytes = 256 * 1024;
  final http.Client _http;

  /// Çözülmüş JSON gövdesini, gövde yoksa `null` döndürür.
  ///
  /// [body] bir [Uint8List] ise ham dosya, [FormBody] ise form, değilse JSON
  /// olarak gönderilir.
  Future<Object?> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? accessToken,
  }) async =>
      _decode(
        await _request(
          method,
          path,
          query: query,
          body: body,
          accessToken: accessToken,
        ),
      );

  /// Yetki isteyen görseller gibi JSON olmayan yanıtlar için.
  Future<Uint8List> fetchBytes(String path, {String? accessToken}) async =>
      (await _request('GET', path, accessToken: accessToken)).bodyBytes;

  Future<http.Response> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? accessToken,
  }) async {
    final Uri url = baseUrl.replace(path: path, queryParameters: query);
    final (http.BaseRequest request, Duration limit) = body is FormBody
        ? (_formRequest(method, url, body), formTimeout)
        : _plainRequest(method, url, body);
    request.headers['Accept'] = 'application/json';
    if (accessToken != null) {
      request.headers['Authorization'] = 'Bearer $accessToken';
    }

    final http.Response response;
    try {
      response = await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(limit);
    } on Exception {
      throw const ApiException(
        'Sunucuya ulaşılamadı. Bağlantınızı kontrol edin.',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }
    throw ApiException(
      _errorMessage(response.statusCode, _decode(response)),
      statusCode: response.statusCode,
    );
  }

  (http.Request, Duration) _plainRequest(
    String method,
    Uri url,
    Object? body,
  ) {
    final http.Request request = http.Request(method, url);
    if (body is Uint8List) {
      request.headers['Content-Type'] = 'application/octet-stream';
      request.bodyBytes = body;
    } else if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    return (
      request,
      request.bodyBytes.length > _largeBodyBytes ? uploadTimeout : timeout,
    );
  }

  static http.MultipartRequest _formRequest(
    String method,
    Uri url,
    FormBody body,
  ) =>
      http.MultipartRequest(method, url)
        ..fields.addAll(body.fields)
        ..files.addAll([
          for (final UploadFile file in body.files)
            http.MultipartFile(
              file.field,
              file.openRead(),
              file.length,
              filename: file.name,
            ),
        ]);

  static Object? _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      // Vekil sunucuların HTML hata sayfaları gibi.
      if (response.statusCode >= 400) return null;
      throw ApiException(
        'Sunucudan beklenmeyen bir yanıt geldi.',
        statusCode: response.statusCode,
      );
    }
  }

  static String _errorMessage(int statusCode, Object? json) {
    if (json is Map<String, dynamic>) {
      final Object? errors = json['errors'];
      if (statusCode == 400 && errors is Map<String, dynamic>) {
        return [
          for (final Object? messages in errors.values)
            if (messages is List<dynamic>) ...messages,
        ].join('\n');
      }
      final Object? detail = json['detail'];
      // 503, geçici bir durumu vatandaşa anlatan bilinçli bir yanıttır.
      if ((statusCode < 500 || statusCode == 503) && detail is String) {
        return detail;
      }
    }
    return switch (statusCode) {
      401 => 'Oturumunuz sona erdi. Lütfen yeniden giriş yapın.',
      403 => 'Bu işlem için yetkiniz yok.',
      404 => 'Kayıt bulunamadı.',
      413 => 'Dosya çok büyük.',
      429 => 'Çok fazla deneme yapıldı. Bir dakika sonra tekrar deneyin.',
      _ => 'Bir sorun oluştu. Lütfen tekrar deneyin.',
    };
  }
}
