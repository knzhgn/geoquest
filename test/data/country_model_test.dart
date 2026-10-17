import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/data/datasources/remote/countries_api.dart';
import 'package:geoquest/data/models/country_mapper.dart';
import 'package:geoquest/data/models/country_model.dart';

import '../fixtures/country_fixtures.dart';

void main() {
  group('CountryModel.fromJson', () {
    test('разбирает полный ответ REST Countries', () {
      final model = CountryModel.fromJson(jsonDecode(kazakhstanJson) as Map<String, dynamic>);

      expect(model.cca3, 'KAZ');
      expect(model.name.common, 'Kazakhstan');
      expect(model.capital, ['Astana']);
      expect(model.population, 20330104);
      expect(model.area, 2724900.0);
      expect(model.languages.values, ['Kazakh', 'Russian']);
      expect(model.currencies!['KZT']!.symbol, '₸');
      expect(model.translations!['rus']!.common, 'Казахстан');
    });

    test('подставляет значения по умолчанию, если полей нет', () {
      final model = CountryModel.fromJson(jsonDecode(antarcticaJson) as Map<String, dynamic>);

      expect(model.capital, isEmpty);
      expect(model.area, isNull);
      expect(model.languages, isEmpty);
      expect(model.borders, isEmpty);
      expect(model.latlng, [-90.0, 0.0]);
    });

    test('toJson → fromJson сохраняет данные (нужно для кэша)', () {
      final original = CountryModel.fromJson(jsonDecode(kazakhstanJson) as Map<String, dynamic>);
      final restored = CountryModel.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
      );
      expect(restored.toEntity(), original.toEntity());
      expect(restored.toEntity().currencies, original.toEntity().currencies);
    });
  });

  group('toEntity', () {
    test('берёт русское название, столицу и координаты', () {
      final country =
          CountryModel.fromJson(jsonDecode(kazakhstanJson) as Map<String, dynamic>).toEntity();

      expect(country.nameRu, 'Казахстан');
      expect(country.displayName('ru'), 'Казахстан');
      expect(country.displayName('en'), 'Kazakhstan');
      expect(country.capital, 'Astana');
      expect(country.latitude, 48.0);
      expect(country.currencies.single, 'Kazakhstani tenge, ₸ (KZT)');
      expect(country.density, closeTo(7.46, 0.01));
    });

    test('без перевода и столицы', () {
      final country =
          CountryModel.fromJson(jsonDecode(antarcticaJson) as Map<String, dynamic>).toEntity();

      expect(country.nameRu, 'Antarctica');
      expect(country.capital, isNull);
      expect(country.hasCapital, isFalse);
      expect(country.density, isNull);
    });
  });

  test('CountryMapper: сущность ↔ Map для избранного', () {
    final country =
        CountryModel.fromJson(jsonDecode(kazakhstanJson) as Map<String, dynamic>).toEntity();
    final restored = CountryMapper.fromMap(
      jsonDecode(jsonEncode(CountryMapper.toMap(country))) as Map<String, dynamic>,
    );
    expect(restored, country);
    expect(restored.borders, country.borders);
    expect(restored.nameRu, 'Казахстан');
  });

  test('CountriesApi.enrich: запись mledoze + население Всемирного банка → CountryModel', () {
    final raw = {
      'name': {'common': 'Kazakhstan', 'official': 'Republic of Kazakhstan', 'native': {}},
      'cca2': 'KZ',
      'cca3': 'KAZ',
      'capital': ['Astana'],
      'region': 'Asia',
      'subregion': '',
      'area': 2724900,
      'latlng': [48, 68],
      'languages': {'kaz': 'Kazakh'},
      'translations': {
        'rus': {'official': 'Республика Казахстан', 'common': 'Казахстан'},
      },
    };
    final country =
        CountryModel.fromJson(CountriesApi.enrich(raw, {'KAZ': 20843754})).toEntity();

    expect(country.population, 20843754);
    expect(country.flagUrl, 'https://flagcdn.com/w320/kz.png');
    expect(country.subregion, isNull);
    expect(country.nameRu, 'Казахстан');
    expect(country.area, 2724900);
    expect(country.timezones, isEmpty);
  });
}
