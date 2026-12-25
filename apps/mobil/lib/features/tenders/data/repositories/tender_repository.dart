import 'package:agri_ortak/agri_ortak.dart';

/// Belediye sitesindeki tüm ilanların listesi.
final Uri allTendersUrl = Uri.https('www.agri.bel.tr', '/ihale-ilanlari/');

/// İhale ilanları veri kaynağı.
abstract interface class TenderRepository {
  /// En yeni ilan önce gelir.
  Future<List<Tender>> fetchAll();

  Future<Tender?> findById(String id);
}

/// İhale ilanlarını belediye API'sinden okur.
class ApiTenderRepository implements TenderRepository {
  const ApiTenderRepository(this._api);

  static const String _path = '/api/tenders';

  final ApiClient _api;

  @override
  Future<List<Tender>> fetchAll() async {
    final Object? json = await _api.send('GET', _path);
    return [
      for (final Object? item in json! as List<dynamic>)
        Tender.fromJson(item! as Map<String, dynamic>),
    ];
  }

  @override
  Future<Tender?> findById(String id) async {
    try {
      final Object? json = await _api.send('GET', '$_path/$id');
      return Tender.fromJson(json! as Map<String, dynamic>);
    } on ApiException catch (error) {
      if (error.isNotFound) return null;
      rethrow;
    }
  }
}

/// Testlerde kullanılan, belediye sitesindeki "İhale İlanları" listesinin ilk
/// sayfasından alınmış örnek kayıtlar (21 Aralık 2026).
class MockTenderRepository implements TenderRepository {
  const MockTenderRepository();

  static Uri _page(String slug, String id) =>
      Uri.https('www.agri.bel.tr', '/ihale/$slug/$id/');

  static final List<Tender> _items = [
    Tender(
      id: '52',
      title: 'Otogar içindeki 36 adet işyerinin kira ilanı',
      publishedAt: DateTime(2026, 8, 28, 8, 48),
      summary: "Fırat Mahallesi Çevre Yolu Bulvarı No:149'daki otogarda "
          'bulunan 36 işyeri (büfe, yazıhane, kahvehane, emanethane, lokanta, '
          'WC), Leylekpınar ve Alpaslan mahallelerindeki birer WC ile Hayvan '
          "Borsası'ndaki 4 ahır, 2886 sayılı Devlet İhale Kanunu'nun 45. "
          'maddesine göre açık teklif usulüyle 3 yıllığına ayrı ayrı kiraya '
          'verilecektir.',
      officialUrl: _page(
        'belediyemize-tahsisli-olan-agri-ili-merkez-ilcesi-sucatagi-koyu-'
            '908-numarali-parsel-uzerinde-bulunan-firat-mahallesi-cevre-yolu-'
            'bulvari-no149-adresindeki-otogarin-icindeki-36-otuzalti-adet-'
            'isyerinin-kira-ilani',
        '52',
      ),
    ),
    Tender(
      id: '49',
      title: 'Leylekpınar Mahallesi 80 ada ve 847 ada parselleri '
          '(3194 sayılı İmar Kanunu 18. madde)',
      publishedAt: DateTime(2026, 8, 3, 15, 58),
      number: 'E-62589961-754-51229',
      officialUrl: _page(
        'agri-ili-merkez-ilcesi-leylekpinar-mahallesi-agri-ili-merkez-ilcesi-'
            'leylekpinar-mahallesi-80-ada-7-8-10-11-12-13-14-15-16-17-18-1920-'
            '21-22-ve-30-31-32-ve-33-numarali-parseller-ile-847-ada-1-2-3-4-'
            '56-7-ve-8-numarali-parseller-3194-sayili-imar-kanunun-18mad',
        '49',
      ),
    ),
    Tender(
      id: '46',
      title: 'Leylekpınar Mahallesi 845 ada 11 ve 12 numaralı parseller '
          '(3194 sayılı İmar Kanunu 18. madde)',
      publishedAt: DateTime(2026, 8, 3, 15, 58),
      number: 'E-62589961-754-51231',
      officialUrl: _page(
        'agri-ili-merkez-ilcesi-agri-ili-merkez-ilcesi-leylekpinar-mahallesi-'
            'agri-ili-merkez-ilcesi-leylekpinar-mahallesi-845-ada-11-ve-12-'
            '3194-sayili-imar-kanunun-18maddesi-uyarinca-duzenleme-sahasina-'
            'alinmis-olup-24072026-tarih-ve-148-sayili-encumen-karari-ile-a',
        '46',
      ),
    ),
    Tender(
      id: '5',
      title: 'Taksi Durağı ve Büfe',
      publishedAt: DateTime(2018, 2, 15, 10),
      officialUrl: _page('taksi-duragi-ve-bufe', '5'),
    ),
    Tender(
      id: '11',
      title: 'Ağrı Park Mimari Mühendislik ve Alt Yapı Uygulama Projeleri',
      publishedAt: DateTime(2018, 2, 6),
      officialUrl: _page(
        'agri-park-mimari-muhendislik-ve-alt-yapi-uygulama-projeleri',
        '11',
      ),
    ),
    Tender(
      id: '8',
      title: 'Taşlıçay Deresi Karayolları Mevkii Dere Islahı Yapım Projesi '
          'İşi',
      publishedAt: DateTime(2018, 2, 1),
      officialUrl: _page(
        'taslicay-deresi-karayollari-mevkii-dere-islahi-yapim-projesi-isi',
        '8',
      ),
    ),
    Tender(
      id: '9',
      title: 'Hanibaba Caddesi Altgeçit ve Üst Meydan Uygulama Projelerinin '
          'Hazırlanması Hizmet Alım İşi',
      publishedAt: DateTime(2018, 1, 31),
      officialUrl: _page(
        'hanibaba-caddesi-altgecit-ve-ust-meydan-uygulama-projelerinin-'
            'hazirlanmasi-hizmet-alim-isi',
        '9',
      ),
    ),
    Tender(
      id: '10',
      title: 'Ağrı Belediye Hizmet Binası ve Yeraltı Otoparkı Uygulama '
          'Projelerinin Hazırlanması',
      publishedAt: DateTime(2018, 1, 31),
      officialUrl: _page(
        'agri-belediye-hizmet-binasi-ve-yeralti-otoparki-uygulama-'
            'projelerinin-hazirlanmasi',
        '10',
      ),
    ),
    Tender(
      id: '7',
      title: 'Peyzaj Uygulama Projelerinin Hazırlatılması İşi',
      publishedAt: DateTime(2018, 1, 25),
      officialUrl:
          _page('peyzaj-uygulama-projelerinin-hazirlatilmasi-isi', '7'),
    ),
    Tender(
      id: '6',
      title: '70 Ton Kömür',
      publishedAt: DateTime(2018, 1, 24, 15, 47),
      officialUrl: _page('70-ton-komur', '6'),
    ),
  ];

  @override
  Future<List<Tender>> fetchAll() async => List.unmodifiable(_items);

  @override
  Future<Tender?> findById(String id) async {
    for (final Tender item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }
}
