import '../utils/turkey_time.dart';

/// Belediyenin yayındaki ihale ilanı.
class Tender {
  const Tender({
    required this.id,
    required this.title,
    required this.publishedAt,
    required this.officialUrl,
    this.number,
    this.summary,
    this.tenderAt,
  });

  factory Tender.fromJson(Map<String, dynamic> json) {
    final String? tenderAt = json['tenderAt'] as String?;
    return Tender(
      id: json['id'] as String,
      title: json['title'] as String,
      summary: json['summary'] as String?,
      number: json['number'] as String?,
      tenderAt: tenderAt == null ? null : TurkeyTime.parse(tenderAt),
      officialUrl: Uri.parse(json['officialUrl'] as String),
      publishedAt: DateTime.parse(json['publishedAt'] as String).toLocal(),
    );
  }

  final String id;
  final String title;

  /// İlanın yayımlandığı tarih.
  final DateTime publishedAt;

  /// İlan metni ve şartnamenin yer aldığı resmi sayfa.
  final Uri officialUrl;

  /// İhale (evrak) numarası; yoksa `null`.
  final String? number;

  /// İlanın kısa özeti; yoksa `null`.
  final String? summary;

  /// İhalenin yapılacağı an, Türkiye saatiyle; bilinmiyorsa `null`.
  final DateTime? tenderAt;
}
