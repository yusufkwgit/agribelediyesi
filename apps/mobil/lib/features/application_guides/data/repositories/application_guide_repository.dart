import 'package:agri_ortak/agri_ortak.dart';

/// Başvuru rehberleri veri kaynağı.
abstract interface class ApplicationGuideRepository {
  /// Yayındaki rehberler, belediyenin belirlediği sırayla.
  Future<List<ApplicationGuide>> fetchAll();

  /// Rehber silinmiş veya yayından kaldırılmışsa `null` döner.
  Future<ApplicationGuide?> findById(String id);
}

/// Rehberleri belediye API'sinden okur.
class ApiApplicationGuideRepository implements ApplicationGuideRepository {
  const ApiApplicationGuideRepository(this._api);

  static const String _path = '/api/application-guides';

  final ApiClient _api;

  @override
  Future<List<ApplicationGuide>> fetchAll() async {
    final Object? json = await _api.send('GET', _path);
    return [
      for (final Object? item in json! as List<dynamic>)
        ApplicationGuide.fromJson(item! as Map<String, dynamic>),
    ];
  }

  @override
  Future<ApplicationGuide?> findById(String id) async {
    try {
      final Object? json = await _api.send('GET', '$_path/$id');
      return ApplicationGuide.fromJson(json! as Map<String, dynamic>);
    } on ApiException catch (error) {
      if (error.isNotFound) return null;
      rethrow;
    }
  }
}

/// Testlerde kullanılan uydurma rehberler.
class MockApplicationGuideRepository implements ApplicationGuideRepository {
  const MockApplicationGuideRepository();

  static final List<ApplicationGuide> _items = [
    ApplicationGuide(
      id: 'nikah',
      title: 'Nikah İşlemleri',
      summary: 'Başvuru ve gerekli belgeler',
      phone: '0472 000 00 01',
      onlineUrl: Uri.parse('https://ornek.test/nikah'),
      updatedAt: DateTime(2026, 12, 20),
      sections: const [
        GuideSection(
          title: 'Gerekli belgeler',
          body: 'Aslıyla birlikte getirin:\n- Kimlik\n- Biyometrik fotoğraf',
        ),
        GuideSection(title: 'Nereye başvurulur?', body: 'Evlendirme birimine.'),
      ],
    ),
    ApplicationGuide(
      id: 'defin',
      title: 'Defin İşlemleri',
      updatedAt: DateTime(2026, 12, 20),
      sections: const [
        GuideSection(title: 'Gömme izin belgesi', body: 'Hekim düzenler.'),
      ],
    ),
  ];

  @override
  Future<List<ApplicationGuide>> fetchAll() async => List.unmodifiable(_items);

  @override
  Future<ApplicationGuide?> findById(String id) async =>
      _items.where((item) => item.id == id).firstOrNull;
}
