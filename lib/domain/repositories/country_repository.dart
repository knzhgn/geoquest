import '../entities/countries_page.dart';
import '../entities/country.dart';

/// Контракт доступа к странам.
///
/// Presentation работает только с этим интерфейсом и не знает,
/// откуда пришли данные: из сети, из Hive или из памяти.
abstract interface class CountryRepository {
  /// Все страны мира. [forceRefresh] — игнорировать кэш и сходить в сеть.
  Future<CountriesResult> getAllCountries({bool forceRefresh = false});

  /// Поиск по названию/столице/коду с фильтром по региону и пагинацией.
  /// Результат отсортирован по названию на языке [languageCode].
  Future<CountriesPage> searchCountries({
    String query = '',
    String languageCode = 'ru',
    WorldRegion? region,
    int page = 1,
    int pageSize = 20,
    bool forceRefresh = false,
  });

  /// Подробная информация о стране по коду alpha-3.
  Future<Country> getCountry(String code);

  /// Страны по списку кодов (например, соседи).
  Future<List<Country>> getCountriesByCodes(List<String> codes);
}
