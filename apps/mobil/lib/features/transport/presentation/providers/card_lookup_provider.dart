import 'package:flutter/foundation.dart';

import '../../data/models/transport_card.dart';
import '../../data/repositories/transport_repository.dart';

/// Kart numarasıyla bakiye sorgulama durumu.
class CardLookupProvider extends ChangeNotifier {
  CardLookupProvider({required TransportRepository transportRepository})
      : _transportRepository = transportRepository;

  static final RegExp _nonDigits = RegExp(r'\D');

  final TransportRepository _transportRepository;
  TransportCard? _card;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isDisposed = false;

  /// Son başarılı sorgunun sonucu.
  TransportCard? get card => _card;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> lookUp(String input) async {
    if (_isLoading) return;

    final String number = input.replaceAll(_nonDigits, '');
    _card = null;
    _errorMessage = null;
    if (number.length != TransportCard.numberLength) {
      _errorMessage =
          'Kart numarası ${TransportCard.numberLength} haneli olmalıdır.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();
    try {
      _card = await _transportRepository.fetchCard(number);
      if (_card == null) {
        _errorMessage = 'Bu numaraya ait kart bulunamadı.';
      }
    } on Exception {
      _errorMessage = 'Bakiye sorgulanamadı. Lütfen tekrar deneyin.';
    } finally {
      _isLoading = false;
      // Sorgu sürerken sayfadan çıkılmış olabilir.
      if (!_isDisposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
