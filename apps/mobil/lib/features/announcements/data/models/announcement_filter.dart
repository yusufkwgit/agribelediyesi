import 'package:agri_ortak/agri_ortak.dart';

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
