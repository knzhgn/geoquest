// Неделя 13: integration-тест — сквозной сценарий на реальном устройстве
// или эмуляторе:
//
//   flutter test integration_test            (подключён телефон/эмулятор)
//
// Вход → главная → каталог → карточка страны → избранное → викторина.
// Сеть и Firebase не нужны: приложение запускается в локальном режиме,
// а справочник стран подменяется статическими данными.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/app.dart';
import 'package:geoquest/core/di/injector.dart';
import 'package:geoquest/core/error/failures.dart';
import 'package:geoquest/data/datasources/local/sample_countries.dart';
import 'package:geoquest/domain/entities/countries_page.dart';
import 'package:geoquest/domain/entities/country.dart';
import 'package:geoquest/domain/repositories/country_repository.dart';
import 'package:integration_test/integration_test.dart';

/// Справочник из 8 стран без сети.
class OfflineCountryRepository implements CountryRepository {
  final List<Country> _all = SampleCountries.all;

  @override
  Future<CountriesResult> getAllCountries({bool forceRefresh = false}) async =>
      CountriesResult(_all);

  @override
  Future<CountriesPage> searchCountries({
    String query = '',
    String languageCode = 'ru',
    WorldRegion? region,
    int page = 1,
    int pageSize = 20,
    bool forceRefresh = false,
  }) async {
    final q = query.trim().toLowerCase();
    final filtered = _all
        .where((c) => region == null || c.region == region.apiName)
        .where((c) =>
            q.isEmpty ||
            c.displayName(languageCode).toLowerCase().contains(q) ||
            c.code.toLowerCase() == q)
        .toList()
      ..sort((a, b) => a.displayName(languageCode).compareTo(b.displayName(languageCode)));
    final items = filtered.skip((page - 1) * pageSize).take(pageSize).toList();
    return CountriesPage(
      items: items,
      page: page,
      hasMore: page * pageSize < filtered.length,
      total: filtered.length,
    );
  }

  @override
  Future<Country> getCountry(String code) async =>
      _all.firstWhere((c) => c.code == code, orElse: () => throw const NotFoundFailure());

  @override
  Future<List<Country>> getCountriesByCodes(List<String> codes) async =>
      _all.where((c) => codes.contains(c.code)).toList();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('вход → каталог → карточка → избранное → викторина', (tester) async {
    await configureDependencies(useFirebase: false);
    sl
      ..allowReassignment = true
      ..registerLazySingleton<CountryRepository>(OfflineCountryRepository.new);

    await tester.pumpWidget(const GeoQuestApp());
    await tester.pumpAndSettle();

    // 1. Вход (если сессии ещё нет)
    if (find.byKey(const Key('login_submit')).evaluate().isNotEmpty) {
      await tester.enterText(find.byKey(const Key('login_email')), 'student@almau.edu.kz');
      await tester.enterText(find.byKey(const Key('login_password')), 'secret123');
      await tester.tap(find.byKey(const Key('login_submit')));
      await tester.pumpAndSettle();
    }

    // 2. Главная
    expect(find.text('СТРАНА ДНЯ'), findsOneWidget);

    // 3. Каталог → Япония
    await tester.tap(find.text('Страны').last);
    await tester.pumpAndSettle();
    expect(find.text('Найдено: 8'), findsOneWidget);
    await tester.tap(find.text('Япония'));
    await tester.pumpAndSettle();
    expect(find.text('Japan'), findsWidgets);

    // 4. В избранное (если уже там после прошлого запуска — сначала уберём)
    if (find.byIcon(Icons.favorite).evaluate().isNotEmpty) {
      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite), findsOneWidget);

    // 5. Вкладка «Избранное» показывает страну
    await tester.tap(find.text('Избранное').last);
    await tester.pumpAndSettle();
    expect(find.text('Япония'), findsOneWidget);

    // 6. Викторина целиком: отвечаем на все вопросы
    await tester.tap(find.text('Викторина').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quiz_start')));
    await tester.pumpAndSettle();

    var answered = 0;
    while (find.byKey(const Key('quiz_option_0')).evaluate().isNotEmpty && answered < 20) {
      await tester.tap(find.byKey(const Key('quiz_option_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quiz_next')));
      await tester.pumpAndSettle();
      answered++;
    }
    expect(answered, SampleCountries.all.length);
    expect(find.text('Викторина завершена'), findsOneWidget);
  });
}
