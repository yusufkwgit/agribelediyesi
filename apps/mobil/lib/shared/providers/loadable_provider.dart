import 'package:flutter/foundation.dart';

/// Tek bir veri kaynağını yükleyen ekranlar için yükleniyor/hata durumunu
/// yöneten temel sınıf.
abstract class LoadableProvider<T extends Object> extends ChangeNotifier {
  T? _data;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isDisposed = false;

  T? get data => _data;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  @protected
  String get loadErrorMessage;

  @protected
  Future<T> fetch();

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _data = await fetch();
    } on Exception {
      _errorMessage = loadErrorMessage;
    } finally {
      _isLoading = false;
      // Yükleme sürerken sayfadan çıkılmış olabilir.
      if (!_isDisposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
