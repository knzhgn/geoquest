import '../../../domain/entities/country.dart';

/// Статические данные (неделя 2): несколько стран для эскизов экранов,
/// демо-экрана управления состоянием и тестов. Сеть не нужна.
abstract final class SampleCountries {
  static Country _c(
    String code,
    String iso2,
    String en,
    String ru,
    String official,
    String capital,
    String region,
    String subregion,
    int population,
    double area,
    double lat,
    double lng,
    List<String> languages,
  ) =>
      Country(
        code: code,
        nameEn: en,
        nameRu: ru,
        officialName: official,
        capital: capital,
        region: region,
        subregion: subregion,
        population: population,
        area: area,
        flagUrl: 'https://flagcdn.com/w320/$iso2.png',
        flagDescription: null,
        latitude: lat,
        longitude: lng,
        languages: languages,
        currencies: const [],
        borders: const [],
        timezones: const [],
      );

  static final List<Country> all = [
    _c('KAZ', 'kz', 'Kazakhstan', 'Казахстан', 'Republic of Kazakhstan', 'Astana', 'Asia',
        'Central Asia', 20000000, 2724900, 48, 68, ['Kazakh', 'Russian']),
    _c('UZB', 'uz', 'Uzbekistan', 'Узбекистан', 'Republic of Uzbekistan', 'Tashkent', 'Asia',
        'Central Asia', 36000000, 447400, 41, 64, ['Uzbek', 'Russian']),
    _c('KGZ', 'kg', 'Kyrgyzstan', 'Киргизия', 'Kyrgyz Republic', 'Bishkek', 'Asia',
        'Central Asia', 7000000, 199951, 41, 75, ['Kyrgyz', 'Russian']),
    _c('TUR', 'tr', 'Turkey', 'Турция', 'Republic of Türkiye', 'Ankara', 'Asia',
        'Western Asia', 85000000, 783562, 39, 35, ['Turkish']),
    _c('JPN', 'jp', 'Japan', 'Япония', 'Japan', 'Tokyo', 'Asia', 'Eastern Asia', 125000000,
        377930, 36, 138, ['Japanese']),
    _c('DEU', 'de', 'Germany', 'Германия', 'Federal Republic of Germany', 'Berlin', 'Europe',
        'Western Europe', 83000000, 357114, 51, 9, ['German']),
    _c('FRA', 'fr', 'France', 'Франция', 'French Republic', 'Paris', 'Europe',
        'Western Europe', 68000000, 551695, 46, 2, ['French']),
    _c('BRA', 'br', 'Brazil', 'Бразилия', 'Federative Republic of Brazil', 'Brasília',
        'Americas', 'South America', 203000000, 8515767, -10, -55, ['Portuguese']),
  ];
}
