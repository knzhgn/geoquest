import 'package:geoquest/domain/entities/country.dart';

/// Ответ REST Countries (сокращённый) для тестов разбора JSON.
const kazakhstanJson = '''
{
  "name": {"common": "Kazakhstan", "official": "Republic of Kazakhstan",
           "nativeName": {"kaz": {"official": "Қазақстан Республикасы", "common": "Қазақстан"}}},
  "cca3": "KAZ",
  "capital": ["Astana"],
  "region": "Asia",
  "subregion": "Central Asia",
  "population": 20330104,
  "area": 2724900.0,
  "flags": {"png": "https://flagcdn.com/w320/kz.png", "svg": "https://flagcdn.com/kz.svg",
            "alt": "The flag of Kazakhstan has a turquoise field"},
  "latlng": [48.0, 68.0],
  "languages": {"kaz": "Kazakh", "rus": "Russian"},
  "currencies": {"KZT": {"name": "Kazakhstani tenge", "symbol": "₸"}},
  "borders": ["CHN", "KGZ", "RUS", "TKM", "UZB"],
  "timezones": ["UTC+05:00", "UTC+06:00"],
  "translations": {"rus": {"official": "Республика Казахстан", "common": "Казахстан"}}
}
''';

/// Территория без столицы, площади и языков — проверяем значения по умолчанию.
const antarcticaJson = '''
{
  "name": {"common": "Antarctica", "official": "Antarctica"},
  "cca3": "ATA",
  "region": "Antarctic",
  "population": 1000,
  "flags": {"png": "https://flagcdn.com/w320/aq.png"},
  "latlng": [-90, 0]
}
''';

/// Быстро создать страну для unit-тестов.
Country testCountry(
  String code, {
  String? capital,
  String region = 'Europe',
  int population = 1000000,
  String? nameRu,
}) =>
    Country(
      code: code,
      nameEn: 'Country $code',
      nameRu: nameRu ?? 'Страна $code',
      officialName: 'Republic of $code',
      capital: capital ?? 'Capital $code',
      region: region,
      subregion: null,
      population: population,
      area: 1000,
      flagUrl: 'https://flagcdn.com/w320/${code.toLowerCase()}.png',
      flagDescription: null,
      latitude: 0,
      longitude: 0,
      languages: const [],
      currencies: const [],
      borders: const [],
      timezones: const [],
    );

/// 12 стран: 6 в Европе, 4 в Азии, 2 в Африке.
final testCountries = [
  for (final c in ['FRA', 'DEU', 'ITA', 'ESP', 'POL', 'NLD']) testCountry(c),
  for (final c in ['KAZ', 'UZB', 'JPN', 'CHN']) testCountry(c, region: 'Asia'),
  for (final c in ['EGY', 'KEN']) testCountry(c, region: 'Africa'),
];
