import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/core/crash/crash_reporter.dart';
import 'package:geoquest/core/di/injector.dart';
import 'package:geoquest/core/error/failures.dart';
import 'package:geoquest/core/widgets/flag_image.dart';
import 'package:geoquest/domain/entities/countries_page.dart';
import 'package:geoquest/domain/entities/country.dart';
import 'package:geoquest/domain/entities/quiz.dart';
import 'package:geoquest/domain/repositories/device_repository.dart';
import 'package:geoquest/presentation/countries/countries_bloc.dart';
import 'package:geoquest/presentation/countries/countries_screen.dart';
import 'package:geoquest/presentation/country_detail/country_detail_cubit.dart';
import 'package:geoquest/presentation/country_detail/country_detail_screen.dart';
import 'package:geoquest/presentation/favorites/favorites_cubit.dart';
import 'package:geoquest/presentation/favorites/favorites_screen.dart';
import 'package:geoquest/presentation/home/home_cubit.dart';
import 'package:geoquest/presentation/home/home_screen.dart';
import 'package:geoquest/presentation/map/map_cubit.dart';
import 'package:geoquest/presentation/map/map_screen.dart';
import 'package:geoquest/presentation/quiz/quiz_history_cubit.dart';
import 'package:geoquest/presentation/quiz/quiz_setup_screen.dart';
import 'package:geoquest/presentation/settings/device_section.dart';
import 'package:geoquest/presentation/settings/settings_provider.dart';
import 'package:geoquest/presentation/settings/settings_screen.dart';
import 'package:geoquest/presentation/state_demo/state_demo_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures/country_fixtures.dart';
import '../helpers/test_app.dart';

class FakeCrashReporter implements CrashReporter {
  int testErrors = 0;
  int crashes = 0;

  @override
  bool get enabled => true;

  @override
  Future<void> recordTestError() async => testErrors++;

  @override
  void crash() => crashes++;

  @override
  Future<void> setUser(String? uid) async {}
}

/// Высокий телефонный экран 400×900, чтобы длинные списки помещались.
void usePhoneScreen(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1200, 2700)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() {
    registerFallbackValue(WorldRegion.europe);
    registerFallbackValue(testCountry('FRA'));
  });

  late MockCountryRepository countries;
  late MockFavoritesRepository favorites;
  late MockQuizRepository quiz;

  setUp(() {
    countries = MockCountryRepository();
    favorites = MockFavoritesRepository();
    quiz = MockQuizRepository();
    when(() => countries.getAllCountries()).thenAnswer((_) async => CountriesResult(testCountries));
    when(() => favorites.watch()).thenAnswer((_) => const Stream.empty());
    when(() => favorites.getFavorites()).thenReturn(const []);
    when(() => favorites.isFavorite(any())).thenReturn(false);
    when(() => quiz.bestPercent()).thenReturn(80);
    when(() => quiz.getHistory(limit: any(named: 'limit'))).thenReturn(const []);
  });

  group('Главная', () {
    testWidgets('страна дня, карта, статистика и подсказка о встряхивании', (tester) async {
      usePhoneScreen(tester);
      final cubit = HomeCubit(countries: countries, favorites: favorites, quiz: quiz);
      await cubit.load();

      await tester.pumpWidget(await buildTestApp(
        const HomeScreen(),
        blocs: [BlocProvider<HomeCubit>.value(value: cubit)],
      ));
      await tester.pumpAndSettle();

      expect(find.text('СТРАНА ДНЯ'), findsOneWidget);
      expect(find.text('Быстрая викторина'), findsOneWidget);
      expect(find.byKey(const Key('home_map')), findsOneWidget);
      expect(find.text('${testCountries.length}'), findsOneWidget);
      expect(find.text('80%'), findsOneWidget);
      await tester.scrollUntilVisible(find.textContaining('Встряхните'), 200);
      expect(find.textContaining('Встряхните'), findsOneWidget);
      await cubit.close();
    });

    testWidgets('нет сети и кэша — ошибка с кнопкой «Повторить»', (tester) async {
      usePhoneScreen(tester);
      when(() => countries.getAllCountries(forceRefresh: any(named: 'forceRefresh')))
          .thenThrow(const NetworkFailure());
      final cubit = HomeCubit(countries: countries, favorites: favorites, quiz: quiz);
      await cubit.load();

      await tester.pumpWidget(await buildTestApp(
        const HomeScreen(),
        blocs: [BlocProvider<HomeCubit>.value(value: cubit)],
      ));
      await tester.pump();

      expect(find.text('Нет подключения к интернету'), findsOneWidget);
      expect(find.text('Повторить'), findsOneWidget);
      await cubit.close();
    });

    testWidgets('английский интерфейс', (tester) async {
      usePhoneScreen(tester);
      final cubit = HomeCubit(countries: countries, favorites: favorites, quiz: quiz);
      await cubit.load();

      await tester.pumpWidget(await buildTestApp(
        const HomeScreen(),
        languageCode: 'en',
        blocs: [BlocProvider<HomeCubit>.value(value: cubit)],
      ));
      await tester.pumpAndSettle();

      expect(find.text('COUNTRY OF THE DAY'), findsOneWidget);
      expect(find.text('World map'), findsOneWidget);
      await cubit.close();
    });
  });

  group('Каталог стран', () {
    void stubSearch(Future<CountriesPage> Function() answer) {
      when(() => countries.searchCountries(
            query: any(named: 'query'),
            region: any(named: 'region'),
            languageCode: any(named: 'languageCode'),
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            forceRefresh: any(named: 'forceRefresh'),
          )).thenAnswer((_) => answer());
    }

    Future<CountriesBloc> pumpCatalog(WidgetTester tester) async {
      usePhoneScreen(tester);
      final bloc = CountriesBloc(countries)..add(const CountriesStarted());
      await tester.pumpWidget(await buildTestApp(
        const CountriesScreen(),
        blocs: [BlocProvider<CountriesBloc>.value(value: bloc)],
      ));
      await tester.pumpAndSettle();
      return bloc;
    }

    testWidgets('список, счётчик и фильтр по регионам', (tester) async {
      stubSearch(() async => CountriesPage(
            items: testCountries.take(5).toList(),
            page: 1,
            hasMore: false,
            total: 5,
          ));
      final bloc = await pumpCatalog(tester);

      expect(find.text('Найдено: 5'), findsOneWidget);
      expect(find.text('Страна FRA'), findsOneWidget);
      expect(find.text('Европа'), findsOneWidget);

      await tester.tap(find.text('Азия'));
      await tester.pumpAndSettle();
      expect(bloc.state.region, WorldRegion.asia);
      await bloc.close();
    });

    testWidgets('пустой результат — «Ничего не найдено»', (tester) async {
      stubSearch(() async => const CountriesPage(items: [], page: 1, hasMore: false, total: 0));
      final bloc = await pumpCatalog(tester);

      expect(find.text('Ничего не найдено'), findsOneWidget);
      await bloc.close();
    });

    testWidgets('поиск: ввод текста и очистка', (tester) async {
      stubSearch(() async => CountriesPage(
            items: testCountries.take(2).toList(),
            page: 1,
            hasMore: false,
            total: 2,
          ));
      final bloc = await pumpCatalog(tester);

      await tester.enterText(find.byType(TextField), 'KAZ');
      await tester.pump(CountriesBloc.debounceDuration + const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      expect(bloc.state.query, 'KAZ');

      await tester.tap(find.byIcon(Icons.clear));
      await tester.pump(CountriesBloc.debounceDuration + const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      expect(bloc.state.query, '');
      await bloc.close();
    });

    testWidgets('ошибка сети — ErrorView и повтор', (tester) async {
      var calls = 0;
      stubSearch(() async {
        calls++;
        throw const NetworkFailure();
      });
      final bloc = await pumpCatalog(tester);

      expect(find.text('Нет подключения к интернету'), findsOneWidget);
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();
      expect(calls, 2);
      await bloc.close();
    });
  });

  group('Карточка страны', () {
    final kaz = countryAt('KAZ', 48, 68, capital: 'Астана', borders: ['KGZ']);
    final kgz = countryAt('KGZ', 41, 75);

    Future<CountryDetailCubit> pumpDetail(WidgetTester tester) async {
      usePhoneScreen(tester);
      when(() => countries.getCountry('KAZ')).thenAnswer((_) async => kaz);
      when(() => countries.getCountriesByCodes(['KGZ'])).thenAnswer((_) async => [kgz]);
      final cubit = CountryDetailCubit(countries: countries, favorites: favorites);
      await cubit.load('KAZ');
      await tester.pumpWidget(await buildTestApp(
        const CountryDetailScreen(code: 'KAZ'),
        blocs: [BlocProvider<CountryDetailCubit>.value(value: cubit)],
      ));
      await tester.pumpAndSettle();
      return cubit;
    }

    testWidgets('факты, соседи и кнопка «На карте»', (tester) async {
      final cubit = await pumpDetail(tester);

      expect(find.text('Страна KAZ'), findsOneWidget);
      expect(find.text('Астана'), findsOneWidget);
      expect(find.text('Kazakh, Russian'), findsOneWidget);
      expect(find.byKey(const Key('detail_show_on_map')), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Страна KGZ'), 200);
      expect(find.text('Страна KGZ'), findsOneWidget);
      await cubit.close();
    });

    testWidgets('«в избранное» переключает сердечко', (tester) async {
      when(() => favorites.toggle(any())).thenAnswer((_) async => true);
      final cubit = await pumpDetail(tester);

      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.favorite), findsOneWidget);
      verify(() => favorites.toggle(kaz)).called(1);
      await cubit.close();
    });

    testWidgets('страна не найдена — ошибка', (tester) async {
      usePhoneScreen(tester);
      when(() => countries.getCountry('XXX')).thenThrow(const NotFoundFailure());
      final cubit = CountryDetailCubit(countries: countries, favorites: favorites);
      await cubit.load('XXX');
      await tester.pumpWidget(await buildTestApp(
        const CountryDetailScreen(code: 'XXX'),
        blocs: [BlocProvider<CountryDetailCubit>.value(value: cubit)],
      ));
      await tester.pump();

      expect(find.text('Ничего не найдено'), findsOneWidget);
      expect(find.text('XXX'), findsOneWidget);
      await cubit.close();
    });
  });

  group('Избранное', () {
    testWidgets('пусто — подсказка', (tester) async {
      final cubit = FavoritesCubit(favorites);
      await tester.pumpWidget(await buildTestApp(
        const FavoritesScreen(),
        blocs: [BlocProvider<FavoritesCubit>.value(value: cubit)],
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('Пока пусто'), findsOneWidget);
      await cubit.close();
    });

    testWidgets('свайп удаляет страну и предлагает отменить', (tester) async {
      final controller = StreamController<List<Country>>();
      when(() => favorites.watch()).thenAnswer((_) => controller.stream);
      when(() => favorites.toggle(any())).thenAnswer((_) async => false);
      final cubit = FavoritesCubit(favorites);
      controller.add(testCountries.take(2).toList());

      await tester.pumpWidget(await buildTestApp(
        const FavoritesScreen(),
        blocs: [BlocProvider<FavoritesCubit>.value(value: cubit)],
      ));
      await tester.pumpAndSettle();
      expect(find.byType(Dismissible), findsNWidgets(2));

      await tester.drag(find.text('Страна FRA'), const Offset(-600, 0));
      await tester.pumpAndSettle();

      expect(find.text('Страна FRA'), findsNothing);
      expect(find.text('Отменить'), findsOneWidget);
      verify(() => favorites.toggle(testCountries.first)).called(1);

      await cubit.close();
      await controller.close();
    });
  });

  group('Викторина: выбор', () {
    testWidgets('тип вопросов, регион и история', (tester) async {
      usePhoneScreen(tester);
      when(() => quiz.getHistory(limit: any(named: 'limit'))).thenReturn([
        QuizResult(
          type: QuizType.flagToCountry,
          region: WorldRegion.europe,
          total: 10,
          correct: 9,
          finishedAt: DateTime(2026, 11, 30, 18, 5),
        ),
      ]);
      final cubit = QuizHistoryCubit(quiz)..load();

      await tester.pumpWidget(await buildTestApp(
        const QuizSetupScreen(),
        blocs: [BlocProvider<QuizHistoryCubit>.value(value: cubit)],
      ));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      await tester.tap(find.text('Страна → столица'));
      await tester.pump();
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Африка'));
      await tester.pump();
      final chip = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Африка'));
      expect(chip.selected, isTrue);

      await tester.scrollUntilVisible(find.text('90%'), 200);
      expect(find.text('90%'), findsOneWidget);
      expect(find.textContaining('30.11.2026 18:05'), findsOneWidget);
      await cubit.close();
    });
  });

  group('Настройки', () {
    late FakeDeviceRepository device;
    late FakeCrashReporter crash;

    setUp(() {
      device = FakeDeviceRepository(
        info: const DeviceInfo(
          manufacturer: 'Samsung',
          model: 'SM-A546E',
          osVersion: '14',
          sdkInt: 34,
          batteryLevel: 87,
          isCharging: true,
        ),
      );
      crash = FakeCrashReporter();
      sl
        ..registerSingleton(const CloudStatus(enabled: false))
        ..registerSingleton<DeviceRepository>(device)
        ..registerSingleton<CrashReporter>(crash);
    });

    tearDown(() async {
      await sl.reset();
      ImagePerformance.optimized.value = true;
    });

    testWidgets('тема, язык, устройство, Crashlytics и оптимизация', (tester) async {
      tester.view
        ..physicalSize = const Size(1200, 6000)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(await buildTestApp(const SettingsScreen()));
      await tester.pumpAndSettle();
      final settings = tester.element(find.byType(SettingsScreen)).read<SettingsProvider>();

      // Тема
      await tester.tap(find.text('Тёмная'));
      await tester.pumpAndSettle();
      expect(settings.themeMode, ThemeMode.dark);

      // Длина викторины
      await tester.tap(find.text('15'));
      await tester.pumpAndSettle();
      expect(settings.quizLength, 15);

      // Platform Channel
      expect(find.text('Samsung SM-A546E'), findsOneWidget);
      expect(find.text('Android 14 (API 34)'), findsOneWidget);
      expect(find.text('87% · заряжается'), findsOneWidget);
      await tester.tap(find.text('Проверить вибрацию'));
      expect(device.vibrations, [const Duration(milliseconds: 300)]);

      // Crashlytics
      await tester.tap(find.byKey(const Key('crashlytics_test')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(crash.testErrors, 1);
      expect(find.textContaining('Отчёт отправлен'), findsOneWidget);

      // Неделя 10: переключатель оптимизации
      await tester.tap(find.byKey(const Key('perf_images_switch')));
      await tester.pump();
      expect(ImagePerformance.optimized.value, isFalse);

      // Язык — последним: после него строки на английском
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(settings.languageCode, 'en');
      expect(find.text('Settings'), findsOneWidget);
    });
  });

  group('Устройство и диагностика', () {
    testWidgets('нет нативной части — «только на Android»', (tester) async {
      await tester.pumpWidget(await buildTestApp(
        Scaffold(body: DeviceInfoSection(device: FakeDeviceRepository())),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Доступно только на Android'), findsOneWidget);
    });

    testWidgets('Crashlytics выключен — пояснение', (tester) async {
      await tester.pumpWidget(await buildTestApp(
        const Scaffold(body: CrashlyticsSection(reporter: NoopCrashReporter())),
      ));
      expect(find.textContaining('Crashlytics работает только'), findsOneWidget);
    });
  });

  group('Карта', () {
    testWidgets('ошибка загрузки — повтор', (tester) async {
      final location = MockLocationRepository();
      when(() => countries.getAllCountries()).thenThrow(const NetworkFailure());
      final cubit = MapCubit(countries: countries, location: location);
      await cubit.load();

      await tester.pumpWidget(await buildTestApp(
        const MapScreen(),
        blocs: [BlocProvider<MapCubit>.value(value: cubit)],
      ));
      await tester.pump();

      expect(find.text('Карта мира'), findsOneWidget);
      expect(find.text('Нет подключения к интернету'), findsOneWidget);
      await tester.tap(find.text('Повторить'));
      await tester.pump();
      verify(() => countries.getAllCountries()).called(2);
      await cubit.close();
    });

    for (final (status, text, action) in [
      (LocationStatus.denied, 'Нет доступа к геопозиции', 'Повторить'),
      (LocationStatus.deniedForever, 'Доступ к геопозиции запрещён', 'Настройки'),
      (LocationStatus.serviceDisabled, 'Геолокация на устройстве выключена', 'Настройки'),
      (LocationStatus.unavailable, 'Не удалось определить', 'Повторить'),
    ]) {
      testWidgets('подсказка для $status', (tester) async {
        var settings = 0;
        var retries = 0;
        await tester.pumpWidget(await buildTestApp(
          Scaffold(
            body: LocationNotice(
              status: status,
              onOpenSettings: () => settings++,
              onRetry: () => retries++,
            ),
          ),
        ));
        expect(find.textContaining(text), findsOneWidget);
        await tester.tap(find.text(action));
        expect(settings + retries, 1);
        expect(settings, action == 'Настройки' ? 1 : 0);
      });
    }

    testWidgets('нет проблем с геопозицией — подсказки нет', (tester) async {
      await tester.pumpWidget(await buildTestApp(
        Scaffold(
          body: LocationNotice(
            status: LocationStatus.found,
            onOpenSettings: () {},
            onRetry: () {},
          ),
        ),
      ));
      expect(find.byKey(const Key('location_notice')), findsNothing);
    });

    testWidgets('карточка выбранной страны с расстоянием', (tester) async {
      var opened = false;
      await tester.pumpWidget(await buildTestApp(
        Scaffold(
          body: SelectedCountryCard(
            country: countryAt('KGZ', 41, 75, capital: 'Бишкек'),
            distanceKm: 1234.4,
            onOpen: () => opened = true,
          ),
        ),
      ));
      expect(find.text('Страна KGZ'), findsOneWidget);
      expect(find.text('Столица: Бишкек'), findsOneWidget);
      expect(find.text('1 234 км от вас'), findsOneWidget);
      await tester.tap(find.byKey(const Key('map_selected_card')));
      expect(opened, isTrue);
    });
  });

  testWidgets('Демо состояния: три вкладки и счётчик избранного', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(await buildTestApp(const StateDemoScreen()));
    await tester.pumpAndSettle();

    expect(find.text('♥ 0'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await tester.pump();
    expect(find.text('♥ 1'), findsOneWidget);

    for (final tab in ['InheritedWidget', 'Provider']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      expect(find.text('♥ 0'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.favorite_border).first);
      await tester.pump();
      expect(find.text('♥ 1'), findsOneWidget);
    }
  });

  test('ImagePerformance.flagUrlFor подбирает ширину flagcdn', () {
    const url = 'https://flagcdn.com/w320/kz.png';
    expect(ImagePerformance.flagUrlFor(url, 100), 'https://flagcdn.com/w160/kz.png');
    expect(ImagePerformance.flagUrlFor(url, 30), 'https://flagcdn.com/w40/kz.png');
    expect(ImagePerformance.flagUrlFor(url, 5000), 'https://flagcdn.com/w640/kz.png');
    expect(ImagePerformance.flagUrlFor('https://example.com/w320/a.png', 10),
        'https://example.com/w320/a.png');
  });
}
