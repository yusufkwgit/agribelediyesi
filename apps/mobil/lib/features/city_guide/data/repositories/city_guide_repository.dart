import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../../core/constants/app_constants.dart';
import '../models/city_guide.dart';

/// Şehir tanıtım verisine erişim sözleşmesi.
abstract interface class CityGuideRepository {
  Future<CityGuide> fetchGuide();
}

/// Veriyi uygulamayla gelen JSON dosyasından okur.
class AssetCityGuideRepository implements CityGuideRepository {
  const AssetCityGuideRepository();

  @override
  Future<CityGuide> fetchGuide() async {
    final String source = await rootBundle.loadString(AppAssets.cityGuide);
    return CityGuide.fromJson(jsonDecode(source) as Map<String, dynamic>);
  }
}
