/// Belediyenin ihale ilanı.
class Tender {
  const Tender({
    required this.id,
    required this.title,
    required this.publishedAt,
    required this.officialUrl,
    this.number,
    this.summary,
  });

  final String id;
  final String title;

  /// İlanın sitede yayımlandığı tarih.
  final DateTime publishedAt;

  /// İlan metni, şartname ve ihale tarihinin yer aldığı resmi sayfa.
  final Uri officialUrl;

  /// İhale (evrak) numarası; sitede yoksa `null`.
  final String? number;

  /// İlanın kısa özeti; yoksa `null`.
  final String? summary;
}
