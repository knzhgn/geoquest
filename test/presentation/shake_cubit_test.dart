import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/core/error/failures.dart';
import 'package:geoquest/domain/entities/countries_page.dart';
import 'package:geoquest/domain/services/shake_detector.dart';
import 'package:geoquest/presentation/shake/shake_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures/country_fixtures.dart';
import '../helpers/test_app.dart';

void main() {
  late MockCountryRepository countries;
  late FakeDeviceRepository device;

  setUp(() {
    countries = MockCountryRepository();
    device = FakeDeviceRepository();
    when(() => countries.getAllCountries()).thenAnswer((_) async => CountriesResult(testCountries));
  });

  ShakeCubit build() => ShakeCubit(device: device, countries: countries, random: Random(1));

  AccelerometerReading strong(int ms) =>
      AccelerometerReading(30, 0, 0, DateTime(2026).add(Duration(milliseconds: ms)));

  test('встряхивание → вибрация через канал и случайная страна', () async {
    final cubit = build()..start();
    expect(cubit.isListening, isTrue);

    device.accelerometerController
      ..add(strong(0))
      ..add(strong(100));
    final state = await cubit.stream.first;

    expect(state.shakeCount, 1);
    expect(testCountries, contains(state.picked));
    expect(device.vibrations, [const Duration(milliseconds: 80)]);
    await cubit.close();
  });

  test('слабые движения игнорируются', () async {
    final cubit = build()..start();
    device.accelerometerController
      ..add(AccelerometerReading(0, 0, 9.8, DateTime(2026)))
      ..add(AccelerometerReading(1, 1, 9.8, DateTime(2026, 1, 1, 0, 0, 1)));
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.picked, isNull);
    expect(device.vibrations, isEmpty);
    await cubit.close();
  });

  test('stop отписывается от датчика', () async {
    final cubit = build()..start();
    await cubit.stop();
    expect(cubit.isListening, isFalse);
    expect(device.accelerometerController.hasListener, isFalse);
    await cubit.close();
  });

  test('каждое встряхивание — новое состояние, даже если страна та же', () async {
    when(() => countries.getAllCountries())
        .thenAnswer((_) async => CountriesResult([testCountries.first]));
    final cubit = build();
    await cubit.onShake();
    await cubit.onShake();
    expect(cubit.state.shakeCount, 2);
    expect(cubit.state.picked, testCountries.first);
    await cubit.close();
  });

  test('нет данных о странах — встряхивание без перехода', () async {
    when(() => countries.getAllCountries()).thenThrow(const CacheFailure());
    final cubit = build();
    await cubit.onShake();
    expect(cubit.state.picked, isNull);
    expect(device.vibrations, hasLength(1));
    await cubit.close();
  });
}
