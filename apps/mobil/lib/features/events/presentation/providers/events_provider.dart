import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';

import '../../data/repositories/event_repository.dart';

/// Etkinlikler ekranının durumu.
class EventsProvider extends ChangeNotifier {
  EventsProvider({required EventRepository eventRepository})
      : _eventRepository = eventRepository;

  final EventRepository _eventRepository;

  List<Event> _events = const [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _isDisposed = false;

  List<Event> get events => _events;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadEvents() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _events = await _eventRepository.fetchUpcoming();
    } on Exception {
      _errorMessage = 'Etkinlikler yüklenemedi.';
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
