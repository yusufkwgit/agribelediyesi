/// Duyuru kartında etiket olarak gösterilen kategori.
enum AnnouncementCategory {
  infrastructure('Altyapı'),
  tax('Vergi'),
  zoning('İmar'),
  tender('İhale');

  const AnnouncementCategory(this.label);

  final String label;
}

/// Filtre çubuğundaki seçenekler; biri birden çok kategoriyi kapsayabilir.
enum AnnouncementFilter {
  infrastructure('Altyapı', {AnnouncementCategory.infrastructure}),
  tax('Vergi', {AnnouncementCategory.tax}),
  zoningAndTender('İmar & İhale', {
    AnnouncementCategory.zoning,
    AnnouncementCategory.tender,
  });

  const AnnouncementFilter(this.label, this.categories);

  final String label;
  final Set<AnnouncementCategory> categories;
}

/// Belediye duyurusu.
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.summary,
    required this.category,
    required this.publishedAt,
  });

  final String id;
  final String title;
  final String summary;
  final AnnouncementCategory category;
  final DateTime publishedAt;
}
