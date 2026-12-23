import 'package:flutter/widgets.dart';

/// Hizmetin sunulduğu resmi site.
enum ServicePortal {
  municipality('Belediye portalı', 'ebelediye.agri.bel.tr'),
  eDevlet('e-Devlet', 'www.turkiye.gov.tr');

  const ServicePortal(this.label, this.host);

  final String label;
  final String host;
}

/// Resmi bir sitede açılan e-belediye hizmeti.
class EMunicipalityService {
  const EMunicipalityService({
    required this.title,
    required this.icon,
    required this.portal,
    required this.path,
  });

  final String title;
  final IconData icon;
  final ServicePortal portal;

  /// [portal] içindeki sayfa yolu.
  final String path;

  Uri get uri => Uri.https(portal.host, path);
}

/// Başlık altında gruplanan hizmetler.
class EMunicipalityGroup {
  const EMunicipalityGroup({required this.title, required this.services});

  final String title;
  final List<EMunicipalityService> services;
}
