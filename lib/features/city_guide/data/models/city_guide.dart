import 'city_image.dart';
import 'city_place.dart';
import 'city_topic.dart';

/// `assets/data/city_guide.json` dosyasının tamamı.
class CityGuide {
  const CityGuide({
    required this.topics,
    required this.places,
    this.photos = const [],
  });

  factory CityGuide.fromJson(Map<String, dynamic> json) => CityGuide(
        topics: [
          for (final Object? item in json['topics'] as List<dynamic>)
            CityTopic.fromJson(item! as Map<String, dynamic>),
        ],
        places: [
          for (final Object? item in json['places'] as List<dynamic>)
            CityPlace.fromJson(item! as Map<String, dynamic>),
        ],
        photos: [
          for (final Object? item in json['photos'] as List<dynamic>)
            CityImage.fromJson(item! as Map<String, dynamic>),
        ],
      );

  final List<CityTopic> topics;
  final List<CityPlace> places;

  /// "Eski Fotoğraflarla Ağrı" sayfasındaki görseller.
  final List<CityImage> photos;

  /// Konuyu bulur; yoksa `null` döner.
  CityTopic? findTopic(String id) {
    for (final CityTopic topic in topics) {
      if (topic.id == id) return topic;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'topics': [for (final CityTopic topic in topics) topic.toJson()],
        'places': [for (final CityPlace place in places) place.toJson()],
        'photos': [for (final CityImage photo in photos) photo.toJson()],
      };
}
