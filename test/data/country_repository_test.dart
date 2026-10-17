import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/core/error/failures.dart';
import 'package:geoquest/data/datasources/local/country_cache_data_source.dart';
import 'package:geoquest/data/datasources/remote/rest_countries_api.dart';
import 'package:geoquest/data/models/country_model.dart';
import 'package:geoquest/data/repositories/country_repository_impl.dart';
import 'package:geoquest/domain/entities/countries_page.dart';
import 'package:mocktail/mocktail.dart';

class MockApi extends Mock implements RestCountriesApi {}

class MockCache extends Mock implements CountryCacheDataSource {}

CountryModel model(String code, {String region = 'Europe', String? ru, String? capital}) =>
    CountryModel(
      name: CountryNameModel(common: 'Country $code', official: 'Republic of $code'),
      cca3: code,
      flags: FlagsModel(png: 'https://flagcdn.com/w320/${code.toLowerCase()}.png'),
      capital: [capital ?? 'Capital $code'],
      region: region,
      population: 1000,
      translations: ru == null ? null : {'rus': CountryNameModel(common: ru, official: ru)},
    );

void main() {
  late MockApi api;
  late MockCache cache;
  late CountryRepositoryImpl repository;
  final now = DateTime(2026, 10, 17, 12);

  // 45 стран: 30 в Европе, 15 в Азии.
  final models = [
    for (var i = 0; i < 30; i++) model('E${i.toString().padLeft(2, '0')}'),
    for (var i = 0; i < 15; i++) model('A${i.toString().padLeft(2, '0')}', region: 'Asia'),
  ];

  setUpAll(() => registerFallbackValue(<CountryModel>[]));

  setUp(() {
    api = MockApi();
    cache = MockCache();
    repository = CountryRepositoryImpl(api: api, cache: cache, clock: () => now);
    when(() => cache.saveAll(any())).thenAnswer((_) async {});
    when(() => cache.allSavedAt).thenReturn(null);
    when(() => cache.readAll()).thenReturn(null);
  });

  group('getAllCountries', () {
    test('сеть доступна → данные из API сохраняются в кэш', () async {
      when(() => api.fetchAll()).thenAnswer((_) async => models);

      final result = await repository.getAllCountries();

      expect(result.countries, hasLength(45));
      expect(result.fromCache, isFalse);
      verify(() => cache.saveAll(models)).called(1);
    });

    test('свежий кэш → запроса в сеть нет', () async {
      when(() => cache.allSavedAt).thenReturn(now.subtract(const Duration(hours: 1)));
      when(() => cache.readAll()).thenReturn(models);

      final result = await repository.getAllCountries();

      expect(result.countries, hasLength(45));
      verifyNever(() => api.fetchAll());
    });

    test('нет сети → старый кэш с пометкой fromCache', () async {
      when(() => cache.allSavedAt).thenReturn(now.subtract(const Duration(days: 3)));
      when(() => cache.readAll()).thenReturn(models.take(5).toList());
      when(() => api.fetchAll()).thenThrow(const NetworkFailure());

      final result = await repository.getAllCountries();

      expect(result.fromCache, isTrue);
      expect(result.countries, hasLength(5));
    });

    test('нет сети и нет кэша → ошибка', () async {
      when(() => api.fetchAll()).thenThrow(const NetworkFailure());

      await expectLater(repository.getAllCountries(), throwsA(isA<NetworkFailure>()));
    });

    test('второй вызов берёт данные из памяти', () async {
      when(() => api.fetchAll()).thenAnswer((_) async => models);

      await repository.getAllCountries();
      await repository.getAllCountries();

      verify(() => api.fetchAll()).called(1);
    });
  });

  group('searchCountries', () {
    setUp(() => when(() => api.fetchAll()).thenAnswer((_) async => models));

    test('пагинация по 20', () async {
      final page1 = await repository.searchCountries(page: 1, pageSize: 20);
      final page3 = await repository.searchCountries(page: 3, pageSize: 20);

      expect(page1.items, hasLength(20));
      expect(page1.hasMore, isTrue);
      expect(page1.total, 45);
      expect(page3.items, hasLength(5));
      expect(page3.hasMore, isFalse);
    });

    test('фильтр по региону', () async {
      final page = await repository.searchCountries(region: WorldRegion.asia, pageSize: 100);
      expect(page.total, 15);
      expect(page.items.every((c) => c.region == 'Asia'), isTrue);
    });

    test('поиск без учёта регистра по названию, столице и коду', () async {
      expect((await repository.searchCountries(query: 'country e0')).total, 10);
      expect((await repository.searchCountries(query: 'CAPITAL A14')).total, 1);
      expect((await repository.searchCountries(query: 'e05')).items.single.code, 'E05');
    });

    test('поиск по русскому названию', () async {
      when(() => api.fetchAll()).thenAnswer(
        (_) async => [model('KAZ', ru: 'Казахстан', region: 'Asia'), model('FRA', ru: 'Франция')],
      );
      final page = await repository.searchCountries(query: 'казах');
      expect(page.items.single.code, 'KAZ');
    });

    test('сортировка по названию на выбранном языке', () async {
      when(() => api.fetchAll()).thenAnswer(
        (_) async => [
          model('DEU', ru: 'Германия'),
          model('AUT', ru: 'Австрия'),
          model('BEL', ru: 'Бельгия'),
        ],
      );
      final ru = await repository.searchCountries(languageCode: 'ru');
      expect(ru.items.map((c) => c.code), ['AUT', 'BEL', 'DEU']);
    });
  });

  group('getCountry', () {
    test('нет сети → карточка из кэша', () async {
      when(() => api.fetchByCode('KAZ')).thenThrow(const NetworkFailure());
      when(() => cache.readDetail('KAZ')).thenReturn(model('KAZ', region: 'Asia'));

      final country = await repository.getCountry('kaz');
      expect(country.code, 'KAZ');
    });

    test('404 пробрасывается как NotFoundFailure', () async {
      when(() => api.fetchByCode('XXX')).thenThrow(const NotFoundFailure());
      await expectLater(repository.getCountry('XXX'), throwsA(isA<NotFoundFailure>()));
    });
  });

  test('getCountriesByCodes возвращает только найденные страны', () async {
    when(() => api.fetchAll()).thenAnswer((_) async => models);
    final result = await repository.getCountriesByCodes(['E01', 'NOPE', 'A02']);
    expect(result.map((c) => c.code), ['E01', 'A02']);
  });
}
