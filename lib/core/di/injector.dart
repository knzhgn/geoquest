import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/local/country_cache_data_source.dart';
import '../../data/datasources/local/favorites_data_source.dart';
import '../../data/datasources/local/hive_boxes.dart';
import '../../data/datasources/local/quiz_history_data_source.dart';
import '../../data/datasources/local/session_data_source.dart';
import '../../data/datasources/local/settings_data_source.dart';
import '../../data/datasources/native/device_channel.dart';
import '../../data/datasources/remote/countries_api.dart';
import '../../data/datasources/remote/user_firestore_data_source.dart';
import '../../data/repositories/country_repository_impl.dart';
import '../../data/repositories/favorites_repository_impl.dart';
import '../../data/repositories/firebase_auth_repository.dart';
import '../../data/repositories/geolocator_location_repository.dart';
import '../../data/repositories/local_auth_repository.dart';
import '../../data/repositories/quiz_repository_impl.dart';
import '../../data/services/push_notification_service.dart';
import '../../data/services/user_sync_service.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/country_repository.dart';
import '../../domain/repositories/device_repository.dart';
import '../../domain/repositories/favorites_repository.dart';
import '../../domain/repositories/location_repository.dart';
import '../../domain/repositories/quiz_repository.dart';
import '../../domain/services/quiz_generator.dart';
import '../../presentation/auth/auth_cubit.dart';
import '../../presentation/countries/countries_bloc.dart';
import '../../presentation/country_detail/country_detail_cubit.dart';
import '../../presentation/favorites/favorites_cubit.dart';
import '../../presentation/home/home_cubit.dart';
import '../../presentation/map/map_cubit.dart';
import '../../presentation/quiz/quiz_cubit.dart';
import '../../presentation/quiz/quiz_history_cubit.dart';
import '../../presentation/settings/settings_provider.dart';
import '../../presentation/shake/shake_cubit.dart';
import '../crash/crash_reporter.dart';
import '../firebase/firebase_bootstrap.dart';

/// Глобальный контейнер зависимостей (get_it).
final sl = GetIt.instance;

/// Собирает граф зависимостей. Вызывается один раз в main().
///
/// Правило: классы получают зависимости через конструктор и не вызывают
/// `sl` сами — поэтому в тестах их легко создать с моками.
///
/// [useFirebase] = false — принудительно локальный режим (integration-тест).
Future<void> configureDependencies({bool useFirebase = true}) async {
  // --- Внешние библиотеки ---
  final firebase = useFirebase && await FirebaseBootstrap.init();

  // --- Crashlytics (неделя 14): только Android/iOS и только с Firebase ---
  final CrashReporter crash;
  if (firebase && !kIsWeb) {
    final reporter = FirebaseCrashReporter();
    await reporter.install();
    crash = reporter;
  } else {
    crash = const NoopCrashReporter();
  }

  await Hive.initFlutter();
  final boxes = {
    for (final name in HiveBoxes.all) name: await Hive.openBox<String>(name),
  };
  final prefs = await SharedPreferences.getInstance();

  sl
    ..registerSingleton<CrashReporter>(crash)
    ..registerSingleton<SharedPreferences>(prefs)
    ..registerLazySingleton(CountriesApi.createDio)

    // --- Data sources ---
    ..registerLazySingleton(() => CountriesApi(sl()))
    ..registerLazySingleton(() => CountryCacheDataSource(boxes[HiveBoxes.cache]!))
    ..registerLazySingleton(() => FavoritesDataSource(boxes[HiveBoxes.favorites]!))
    ..registerLazySingleton(() => QuizHistoryDataSource(boxes[HiveBoxes.quizHistory]!))
    ..registerLazySingleton(() => SettingsDataSource(sl()))
    ..registerLazySingleton(() => SessionDataSource(sl()));

  // --- Облако (неделя 8): Firebase, если настроен, иначе локальный режим ---
  final UserCloudStore? cloud = firebase ? UserFirestoreDataSource() : null;
  String? currentUid() => firebase ? FirebaseAuth.instance.currentUser?.uid : null;

  final favorites = FavoritesRepositoryImpl(sl(), cloud: cloud, currentUserId: currentUid);
  final quiz = QuizRepositoryImpl(sl(), cloud: cloud, currentUserId: currentUid);
  final AuthRepository auth = firebase ? FirebaseAuthRepository() : LocalAuthRepository(sl());

  sl
    // --- Repositories (регистрируем по интерфейсу домена) ---
    ..registerLazySingleton<CountryRepository>(
      () => CountryRepositoryImpl(api: sl(), cache: sl()),
    )
    ..registerSingleton<FavoritesRepository>(favorites)
    ..registerSingleton<QuizRepository>(quiz)
    ..registerSingleton<AuthRepository>(auth)
    ..registerSingleton(CloudStatus(enabled: firebase))
    ..registerLazySingleton<LocationRepository>(() => const GeolocatorLocationRepository())
    ..registerLazySingleton<DeviceRepository>(DeviceChannel.new)

    // --- Domain services ---
    ..registerFactory(QuizGenerator.new)

    // --- Presentation ---
    // Глобальные (живут всё время работы приложения):
    ..registerLazySingleton(() => SettingsProvider(sl()))
    ..registerLazySingleton(() => AuthCubit(sl()))
    ..registerLazySingleton(() => FavoritesCubit(sl()))
    // Экранные (новый экземпляр на каждый экран):
    ..registerFactory(() => HomeCubit(countries: sl(), favorites: sl(), quiz: sl()))
    ..registerFactory(() => CountriesBloc(sl()))
    ..registerFactory(() => CountryDetailCubit(countries: sl(), favorites: sl()))
    ..registerFactory(() => QuizCubit(countries: sl(), quiz: sl(), generator: sl()))
    ..registerFactory(() => QuizHistoryCubit(sl()))
    ..registerFactory(() => MapCubit(countries: sl(), location: sl()))
    ..registerFactory(() => ShakeCubit(device: sl(), countries: sl()));

  if (cloud != null) {
    final push = PushNotificationService(cloud: cloud);
    sl.registerSingleton(push);
    UserSyncService(auth: auth, cloud: cloud, favorites: favorites, quiz: quiz, push: push)
        .start();
    // Разрешение на уведомления спрашиваем, не блокируя запуск.
    unawaited(push.start());
  }
}

/// Включено ли облако (Firebase). Экраны показывают это в настройках.
class CloudStatus {
  const CloudStatus({required this.enabled});

  final bool enabled;
}
