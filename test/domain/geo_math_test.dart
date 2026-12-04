import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/domain/entities/geo_point.dart';
import 'package:geoquest/domain/services/geo_math.dart';

import '../helpers/test_app.dart';

void main() {
  group('GeoMath.distanceKm', () {
    test('Алматы → Астана ≈ 970 км', () {
      const almaty = GeoPoint(43.2389, 76.8897);
      const astana = GeoPoint(51.1694, 71.4491);
      expect(GeoMath.distanceKm(almaty, astana), closeTo(970, 25));
    });

    test('расстояние до самой себя — 0', () {
      const p = GeoPoint(10, 20);
      expect(GeoMath.distanceKm(p, p), 0);
    });

    test('противоположные точки — половина окружности Земли', () {
      final d = GeoMath.distanceKm(const GeoPoint(0, 0), const GeoPoint(0, 180));
      expect(d, closeTo(20015, 5));
    });

    test('симметрично', () {
      const a = GeoPoint(-33.9, 18.4);
      const b = GeoPoint(35.7, 139.7);
      expect(GeoMath.distanceKm(a, b), closeTo(GeoMath.distanceKm(b, a), 1e-9));
    });
  });

  group('GeoMath.nearest', () {
    final countries = [
      countryAt('KAZ', 48, 68),
      countryAt('KGZ', 41, 75),
      countryAt('JPN', 36, 138),
      countryAt('BRA', -10, -55),
      countryAt('ATA', null, null), // без координат — пропускается
    ];

    test('сортирует по расстоянию и ограничивает количество', () {
      final result = GeoMath.nearest(const GeoPoint(43.2, 76.9), countries, limit: 2);
      expect(result.map((n) => n.country.code), ['KGZ', 'KAZ']);
      expect(result.first.distanceKm, lessThan(result.last.distanceKm));
    });

    test('страны без координат не участвуют', () {
      final result = GeoMath.nearest(const GeoPoint(-80, 0), countries, limit: 10);
      expect(result, hasLength(4));
      expect(result.any((n) => n.country.code == 'ATA'), isFalse);
    });

    test('пустой список — пустой результат', () {
      expect(GeoMath.nearest(const GeoPoint(0, 0), const []), isEmpty);
    });
  });
}
