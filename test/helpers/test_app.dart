import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geoquest/core/widgets/flag_image.dart';
import 'package:geoquest/data/datasources/local/session_data_source.dart';
import 'package:geoquest/data/datasources/local/settings_data_source.dart';
import 'package:geoquest/data/repositories/local_auth_repository.dart';
import 'package:geoquest/domain/entities/country.dart';
import 'package:geoquest/domain/repositories/country_repository.dart';
import 'package:geoquest/domain/repositories/device_repository.dart';
import 'package:geoquest/domain/repositories/favorites_repository.dart';
import 'package:geoquest/domain/repositories/location_repository.dart';
import 'package:geoquest/domain/repositories/quiz_repository.dart';
import 'package:geoquest/domain/services/shake_detector.dart';
import 'package:geoquest/presentation/auth/auth_cubit.dart';
import 'package:geoquest/presentation/settings/settings_provider.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockCountryRepository extends Mock implements CountryRepository {}

class MockFavoritesRepository extends Mock implements FavoritesRepository {}

class MockQuizRepository extends Mock implements QuizRepository {}

class MockLocationRepository extends Mock implements LocationRepository {}

class MockDeviceRepository extends Mock implements DeviceRepository {}

/// Устройство-заглушка: акселерометр управляется из теста.
class FakeDeviceRepository implements DeviceRepository {
  FakeDeviceRepository({this.info});

  DeviceInfo? info;
  final vibrations = <Duration>[];
  final accelerometerController = StreamController<AccelerometerReading>.broadcast();

  @override
  Future<DeviceInfo?> getDeviceInfo() async => info;

  @override
  Future<void> vibrate(Duration duration) async => vibrations.add(duration);

  @override
  Stream<AccelerometerReading> accelerometer() => accelerometerController.stream;
}

/// Глобальные провайдеры, которые обычно создаёт GeoQuestApp,
/// плюс экран [child]. Флаги — заглушки (в тестах нет сети).
Future<Widget> buildTestApp(
  Widget child, {
  List<BlocProvider> blocs = const [],
  String languageCode = 'ru',
}) async {
  FlagImage.placeholderOnly = true;
  SharedPreferences.setMockInitialValues({'settings.language': languageCode});
  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsProvider(SettingsDataSource(prefs));
  final auth = AuthCubit(LocalAuthRepository(SessionDataSource(prefs)));
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: settings),
      BlocProvider.value(value: auth),
      ...blocs,
    ],
    child: MaterialApp(home: child),
  );
}

/// Страна с координатами (для карты и расстояний).
Country countryAt(
  String code,
  double? lat,
  double? lng, {
  String? capital,
  int population = 1000000,
  List<String> borders = const [],
}) =>
    Country(
      code: code,
      nameEn: 'Country $code',
      nameRu: 'Страна $code',
      officialName: 'Republic of $code',
      capital: capital ?? 'Capital $code',
      region: 'Asia',
      subregion: 'Central Asia',
      population: population,
      area: 1000,
      flagUrl: 'https://flagcdn.com/w320/${code.toLowerCase().substring(0, 2)}.png',
      flagDescription: null,
      latitude: lat,
      longitude: lng,
      languages: const ['Kazakh', 'Russian'],
      currencies: const ['Tenge (₸)'],
      borders: borders,
      timezones: const ['UTC+05:00'],
    );
