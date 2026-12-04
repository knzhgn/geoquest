import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/core/error/failures.dart';
import 'package:geoquest/domain/entities/countries_page.dart';
import 'package:geoquest/domain/entities/geo_point.dart';
import 'package:geoquest/domain/repositories/location_repository.dart';
import 'package:geoquest/presentation/map/map_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/test_app.dart';

void main() {
  late MockCountryRepository countries;
  late MockLocationRepository location;

  final kaz = countryAt('KAZ', 48, 68);
  final kgz = countryAt('KGZ', 41, 75);
  final jpn = countryAt('JPN', 36, 138);
  final noCoords = countryAt('ATA', null, null);
  final all = [kaz, kgz, jpn, noCoords];

  setUp(() {
    countries = MockCountryRepository();
    location = MockLocationRepository();
    when(() => countries.getAllCountries()).thenAnswer((_) async => CountriesResult(all));
    when(() => location.openAppSettings()).thenAnswer((_) async => true);
    when(() => location.openLocationSettings()).thenAnswer((_) async => true);
  });

  MapCubit build() => MapCubit(countries: countries, location: location);

  blocTest<MapCubit, MapState>(
    'load: только страны с координатами, focus выбирает страну',
    build: build,
    act: (c) => c.load(focusCode: 'kgz'),
    expect: () => [
      const MapState(),
      MapState(status: MapStatus.ready, countries: [kaz, kgz, jpn], selected: kgz),
    ],
  );

  blocTest<MapCubit, MapState>(
    'load: ошибка сети → failure с сообщением',
    build: () {
      when(() => countries.getAllCountries()).thenThrow(const NetworkFailure());
      return build();
    },
    act: (c) => c.load(),
    expect: () => [
      const MapState(),
      const MapState(status: MapStatus.failure, error: 'Нет подключения к интернету'),
    ],
  );

  blocTest<MapCubit, MapState>(
    'select и снятие выбора',
    build: build,
    seed: () => MapState(status: MapStatus.ready, countries: [kaz, kgz]),
    act: (c) => c
      ..select(kaz)
      ..select(null),
    expect: () => [
      MapState(status: MapStatus.ready, countries: [kaz, kgz], selected: kaz),
      MapState(status: MapStatus.ready, countries: [kaz, kgz]),
    ],
  );

  blocTest<MapCubit, MapState>(
    'locateMe: позиция найдена → ближайшая страна выбрана',
    build: () {
      when(() => location.getCurrentLocation())
          .thenAnswer((_) async => const LocationFound(GeoPoint(43.24, 76.89)));
      return build();
    },
    seed: () => MapState(status: MapStatus.ready, countries: [kaz, kgz, jpn]),
    act: (c) => c.locateMe(),
    verify: (c) {
      expect(c.state.locationStatus, LocationStatus.found);
      expect(c.state.userLocation, const GeoPoint(43.24, 76.89));
      expect(c.state.selected, kgz);
      expect(c.state.nearby.map((n) => n.country.code), ['KGZ', 'KAZ', 'JPN']);
    },
  );

  blocTest<MapCubit, MapState>(
    'locateMe: отказ → denied, повторный отказ навсегда → deniedForever',
    build: () {
      var calls = 0;
      when(() => location.getCurrentLocation()).thenAnswer(
        (_) async => LocationPermissionDenied(permanently: calls++ > 0),
      );
      return build();
    },
    seed: () => MapState(status: MapStatus.ready, countries: [kaz]),
    act: (c) async {
      await c.locateMe();
      await c.locateMe();
    },
    expect: () => [
      MapState(status: MapStatus.ready, countries: [kaz], locationStatus: LocationStatus.locating),
      MapState(status: MapStatus.ready, countries: [kaz], locationStatus: LocationStatus.denied),
      MapState(status: MapStatus.ready, countries: [kaz], locationStatus: LocationStatus.locating),
      MapState(
        status: MapStatus.ready,
        countries: [kaz],
        locationStatus: LocationStatus.deniedForever,
      ),
    ],
  );

  blocTest<MapCubit, MapState>(
    'openSettings: после «больше не спрашивать» — настройки приложения',
    build: build,
    seed: () => const MapState(status: MapStatus.ready, locationStatus: LocationStatus.deniedForever),
    act: (c) => c.openSettings(),
    verify: (_) {
      verify(() => location.openAppSettings()).called(1);
      verifyNever(() => location.openLocationSettings());
    },
  );

  blocTest<MapCubit, MapState>(
    'служба геолокации выключена → openSettings открывает настройки геолокации',
    build: () {
      when(() => location.getCurrentLocation())
          .thenAnswer((_) async => const LocationServiceDisabled());
      return build();
    },
    seed: () => const MapState(status: MapStatus.ready),
    act: (c) async {
      await c.locateMe();
      await c.openSettings();
    },
    verify: (c) {
      expect(c.state.locationStatus, LocationStatus.serviceDisabled);
      verify(() => location.openLocationSettings()).called(1);
    },
  );

  blocTest<MapCubit, MapState>(
    'позиция недоступна (таймаут) → unavailable',
    build: () {
      when(() => location.getCurrentLocation())
          .thenAnswer((_) async => const LocationUnavailable('timeout'));
      return build();
    },
    seed: () => const MapState(status: MapStatus.ready),
    act: (c) => c.locateMe(),
    verify: (c) => expect(c.state.locationStatus, LocationStatus.unavailable),
  );
}
