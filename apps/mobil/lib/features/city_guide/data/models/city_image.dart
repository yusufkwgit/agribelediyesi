/// Açıklamalı görsel.
class CityImage {
  const CityImage({required this.asset, required this.caption});

  factory CityImage.fromJson(Map<String, dynamic> json) => CityImage(
        asset: json['asset'] as String,
        caption: json['caption'] as String,
      );

  final String asset;
  final String caption;

  Map<String, dynamic> toJson() => {'asset': asset, 'caption': caption};
}
