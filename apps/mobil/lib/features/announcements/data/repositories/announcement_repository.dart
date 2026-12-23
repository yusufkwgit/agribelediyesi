import 'package:agri_ortak/agri_ortak.dart';

/// Duyuru verisine erişim sözleşmesi.
abstract interface class AnnouncementRepository {
  /// Duyuruları yeniden eskiye sıralı döndürür.
  Future<List<Announcement>> fetchAll();

  Future<List<Announcement>> fetchLatest({int limit = 2});

  Future<Announcement?> findById(String id);
}

/// Duyuruları belediye API'sinden okur.
class ApiAnnouncementRepository implements AnnouncementRepository {
  const ApiAnnouncementRepository(this._api);

  static const String _path = '/api/announcements';

  final ApiClient _api;

  @override
  Future<List<Announcement>> fetchAll() => _fetch();

  @override
  Future<List<Announcement>> fetchLatest({int limit = 2}) =>
      _fetch(query: {'limit': '$limit'});

  @override
  Future<Announcement?> findById(String id) async {
    try {
      final Object? json = await _api.send('GET', '$_path/$id');
      return Announcement.fromJson(json! as Map<String, dynamic>);
    } on ApiException catch (error) {
      if (error.isNotFound) return null;
      rethrow;
    }
  }

  Future<List<Announcement>> _fetch({Map<String, String>? query}) async {
    final Object? json = await _api.send('GET', _path, query: query);
    return [
      for (final Object? item in json! as List<dynamic>)
        Announcement.fromJson(item! as Map<String, dynamic>),
    ];
  }
}

/// Testlerde kullanılan örnek duyurular.
class MockAnnouncementRepository implements AnnouncementRepository {
  const MockAnnouncementRepository();

  static final List<Announcement> _items = [
    Announcement(
      id: '1',
      title: 'Kazım Karabekir Mahallesi 400m İçme Suyu Hattı Yenilendi',
      summary: 'Bölgedeki basınç ve hat yenileme çalışmaları tamamlanarak su '
          'akışı normale döndü.',
      category: AnnouncementCategory.infrastructure,
      publishedAt: DateTime(2026, 12, 17),
    ),
    Announcement(
      id: '2',
      title: 'Emlak ve Çevre Temizlik Vergisi 2. Taksit Son Ödeme Tarihi',
      summary: 'Ödemelerinizi E-Belediye üzerinden veya belediye '
          'veznelerinden gerçekleştirebilirsiniz.',
      category: AnnouncementCategory.tax,
      publishedAt: DateTime(2026, 12, 14),
    ),
    Announcement(
      id: '3',
      title: 'İmar Revizyonu Sürecine İlişkin Kamuoyu Açıklaması',
      summary: 'Askı sürecindeki parselasyon planlarına ilişkin itirazlar İmar '
          "Müdürlüğü'ne yapılabilir.",
      category: AnnouncementCategory.zoning,
      publishedAt: DateTime(2026, 12, 9),
    ),
    Announcement(
      id: '4',
      title: '2027 Yılı Taşınmaz Kiralama İhale İlanı',
      summary: 'Belediyemize ait iş yerlerinin açık teklif usulü ihale '
          'şartnamesi yayımlandı.',
      category: AnnouncementCategory.tender,
      publishedAt: DateTime(2026, 12, 5),
    ),
  ];

  @override
  Future<List<Announcement>> fetchAll() async => List.unmodifiable(_items);

  @override
  Future<List<Announcement>> fetchLatest({int limit = 2}) async =>
      _items.take(limit).toList(growable: false);

  @override
  Future<Announcement?> findById(String id) async {
    for (final Announcement item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }
}
