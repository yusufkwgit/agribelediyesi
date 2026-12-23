/// API isteğinin başarısız olması. [message] kullanıcıya gösterilebilir.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;

  /// Sunucuya ulaşılamadıysa `null`.
  final int? statusCode;

  bool get isNotFound => statusCode == 404;
  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => 'ApiException($statusCode): $message';
}
