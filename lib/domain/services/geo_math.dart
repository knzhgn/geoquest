import 'dart:math';

import '../entities/country.dart';
import '../entities/geo_point.dart';

/// Геометрия на сфере — чистый Dart, без Flutter и плагинов.
abstract final class GeoMath {
  /// Средний радиус Земли, км.
  static const earthRadiusKm = 6371.0;

  /// Расстояние по поверхности Земли (формула гаверсинусов), км.
  static double distanceKm(GeoPoint a, GeoPoint b) {
    final dLat = _rad(b.latitude - a.latitude);
    final dLng = _rad(b.longitude - a.longitude);
    final h = pow(sin(dLat / 2), 2) +
        cos(_rad(a.latitude)) * cos(_rad(b.latitude)) * pow(sin(dLng / 2), 2);
    return 2 * earthRadiusKm * asin(min(1.0, sqrt(h)));
  }

  /// Ближайшие к [point] страны (по координатам центра страны).
  ///
  /// Это приближение: центр большой страны может быть дальше, чем центр
  /// соседней маленькой. Для «где я?» и викторины этого достаточно.
  static List<NearbyCountry> nearest(
    GeoPoint point,
    Iterable<Country> countries, {
    int limit = 3,
  }) {
    final withCoords = <NearbyCountry>[
      for (final c in countries)
        if (c.latitude != null && c.longitude != null)
          NearbyCountry(c, distanceKm(point, GeoPoint(c.latitude!, c.longitude!))),
    ]..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return withCoords.take(limit).toList();
  }

  static double _rad(double degrees) => degrees * pi / 180;
}
