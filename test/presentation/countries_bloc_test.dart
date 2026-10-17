import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/core/error/failures.dart';
import 'package:geoquest/domain/entities/countries_page.dart';
import 'package:geoquest/domain/repositories/country_repository.dart';
import 'package:geoquest/presentation/countries/countries_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures/country_fixtures.dart';

class MockCountryRepository extends Mock implements CountryRepository {}

void main() {
  late MockCountryRepository repository;

  final page1 = CountriesPage(
    items: testCountries.take(6).toList(),
    page: 1,
    hasMore: true,
    total: 12,
  );
  final page2 = CountriesPage(
    items: testCountries.skip(6).toList(),
    page: 2,
    hasMore: false,
    total: 12,
  );

  void stubSearch({
    String query = '',
    WorldRegion? region,
    int page = 1,
    required CountriesPage result,
  }) {
    when(() => repository.searchCountries(
          query: query,
          region: region,
          languageCode: any(named: 'languageCode'),
          page: page,
          pageSize: any(named: 'pageSize'),
          forceRefresh: any(named: 'forceRefresh'),
        )).thenAnswer((_) async => result);
  }

  setUpAll(() => registerFallbackValue(WorldRegion.europe));

  setUp(() => repository = MockCountryRepository());

  blocTest<CountriesBloc, CountriesState>(
    'CountriesStarted: loading → success',
    setUp: () => stubSearch(result: page1),
    build: () => CountriesBloc(repository),
    act: (bloc) => bloc.add(const CountriesStarted()),
    expect: () => [
      isA<CountriesState>().having((s) => s.status, 'status', CountriesStatus.loading),
      isA<CountriesState>()
          .having((s) => s.status, 'status', CountriesStatus.success)
          .having((s) => s.items.length, 'items', 6)
          .having((s) => s.hasMore, 'hasMore', true),
    ],
  );

  blocTest<CountriesBloc, CountriesState>(
    'ошибка сети → failure с текстом',
    setUp: () => when(() => repository.searchCountries(
          query: any(named: 'query'),
          region: any(named: 'region'),
          languageCode: any(named: 'languageCode'),
          page: any(named: 'page'),
          pageSize: any(named: 'pageSize'),
          forceRefresh: any(named: 'forceRefresh'),
        )).thenThrow(const NetworkFailure('Нет сети')),
    build: () => CountriesBloc(repository),
    act: (bloc) => bloc.add(const CountriesStarted()),
    expect: () => [
      isA<CountriesState>().having((s) => s.status, 'status', CountriesStatus.loading),
      isA<CountriesState>()
          .having((s) => s.status, 'status', CountriesStatus.failure)
          .having((s) => s.error, 'error', 'Нет сети'),
    ],
  );

  blocTest<CountriesBloc, CountriesState>(
    'следующая страница добавляется к списку',
    setUp: () {
      stubSearch(result: page1);
      stubSearch(page: 2, result: page2);
    },
    build: () => CountriesBloc(repository),
    act: (bloc) async {
      bloc.add(const CountriesStarted());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const CountriesNextPageRequested());
    },
    skip: 2,
    expect: () => [
      isA<CountriesState>().having((s) => s.isLoadingMore, 'isLoadingMore', true),
      isA<CountriesState>()
          .having((s) => s.items.length, 'items', 12)
          .having((s) => s.hasMore, 'hasMore', false),
    ],
  );

  blocTest<CountriesBloc, CountriesState>(
    'поиск с debounce: быстрый ввод → один запрос с последним текстом',
    setUp: () {
      stubSearch(result: page1);
      stubSearch(query: 'fra', result: page2);
    },
    build: () => CountriesBloc(repository),
    seed: () => CountriesState(status: CountriesStatus.success, items: page1.items),
    act: (bloc) async {
      bloc
        ..add(const CountriesQueryChanged('f'))
        ..add(const CountriesQueryChanged('fr'))
        ..add(const CountriesQueryChanged('fra'));
    },
    wait: CountriesBloc.debounceDuration * 2,
    verify: (_) {
      verify(() => repository.searchCountries(
            query: 'fra',
            region: any(named: 'region'),
            languageCode: any(named: 'languageCode'),
            page: 1,
            pageSize: any(named: 'pageSize'),
            forceRefresh: any(named: 'forceRefresh'),
          )).called(1);
      verifyNever(() => repository.searchCountries(
            query: 'f',
            region: any(named: 'region'),
            languageCode: any(named: 'languageCode'),
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            forceRefresh: any(named: 'forceRefresh'),
          ));
    },
  );

  blocTest<CountriesBloc, CountriesState>(
    'смена региона перезагружает список',
    setUp: () {
      stubSearch(result: page1);
      stubSearch(region: WorldRegion.asia, result: page2);
    },
    build: () => CountriesBloc(repository),
    act: (bloc) => bloc.add(const CountriesRegionChanged(WorldRegion.asia)),
    expect: () => [
      isA<CountriesState>().having((s) => s.region, 'region', WorldRegion.asia),
      isA<CountriesState>().having((s) => s.status, 'status', CountriesStatus.loading),
      isA<CountriesState>()
          .having((s) => s.status, 'status', CountriesStatus.success)
          .having((s) => s.items.length, 'items', 6),
    ],
  );
}
