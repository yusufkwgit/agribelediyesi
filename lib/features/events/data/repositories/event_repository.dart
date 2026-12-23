import '../../../../core/constants/app_constants.dart';
import '../models/event.dart';

/// Etkinlik verisine erişim sözleşmesi.
abstract interface class EventRepository {
  /// Yaklaşan etkinlikleri yakından uzağa sıralı döndürür.
  Future<List<Event>> fetchUpcoming();

  Future<Event?> findById(String id);
}

/// Tasarımdaki örnek içerikleri döndüren sahte veri kaynağı.
class MockEventRepository implements EventRepository {
  const MockEventRepository();

  static final List<Event> _items = [
    Event(
      id: '1',
      title: 'Kadına Yönelik Şiddete Karşı Dayanışma Paneli',
      type: 'Panel',
      startsAt: DateTime(2026, 12, 19, 14),
      venue: 'Ağrı Belediyesi Kültür Merkezi',
      imageAsset: AppAssets.eventPanel,
    ),
    Event(
      id: '2',
      title: 'Sivil Toplum Kuruluşlarıyla İstişare Buluşması',
      type: 'Buluşma',
      startsAt: DateTime(2026, 12, 21, 10, 30),
      venue: 'Belediye Meclis Salonu',
    ),
    Event(
      id: '3',
      title: 'Çocuklar İçin Kış Masalları Tiyatrosu',
      type: 'Tiyatro',
      startsAt: DateTime(2026, 12, 24, 13),
      venue: 'Kültür ve Kongre Merkezi',
    ),
    Event(
      id: '4',
      title: 'Ağrı Dağı Kış Fotoğrafçılığı Sergisi',
      type: 'Sergi',
      startsAt: DateTime(2026, 12, 28, 11),
      venue: 'Kent Meydanı Sergi Salonu',
    ),
  ];

  @override
  Future<List<Event>> fetchUpcoming() async => List.unmodifiable(_items);

  @override
  Future<Event?> findById(String id) async {
    for (final Event item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }
}
