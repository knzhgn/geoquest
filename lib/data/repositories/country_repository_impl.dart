import '../../core/error/failures.dart';
import '../../domain/entities/countries_page.dart';
import '../../domain/entities/country.dart';
import '../../domain/repositories/country_repository.dart';
import '../datasources/local/country_cache_data_source.dart';
import '../datasources/remote/countries_api.dart';

/// Реализация [CountryRepository] со стратегией offline-first:
///
/// 1. список уже в памяти → отдаём сразу;
/// 2. в Hive есть свежий кэш (моложе [cacheTtl]) → отдаём кэш без запроса;
/// 3. иначе идём в сеть и сохраняем ответ в Hive;
/// 4. сеть недоступна → отдаём старый кэш с пометкой `fromCache`;
/// 5. кэша тоже нет → ошибка, экран показывает состояние error.
class CountryRepositoryImpl implements CountryRepository {
  CountryRepositoryImpl({
    required CountriesApi api,
    required CountryCacheDataSource cache,
    this.cacheTtl = const Duration(hours: 12),
    DateTime Function()? clock,
  })  : _api = api,
        _cache = cache,
        _clock = clock ?? DateTime.now;

  final CountriesApi _api;
  final CountryCacheDataSource _cache;
  final Duration cacheTtl;
  final DateTime Function() _clock;

  List<Country>? _memory;
  bool _memoryFromCache = false;

  @override
  Future<CountriesResult> getAllCountries({bool forceRefresh = false}) async {
    final memory = _memory;
    if (!forceRefresh && memory != null) {
      return CountriesResult(memory, fromCache: _memoryFromCache);
    }

    if (!forceRefresh) {
      final savedAt = _cache.allSavedAt;
      final cached = _cache.readAll();
      if (cached != null &&
          cached.isNotEmpty &&
          savedAt != null &&
          _clock().difference(savedAt) < cacheTtl) {
        return _remember(cached.map((m) => m.toEntity()).toList(), fromCache: false);
      }
    }

    try {
      final models = await _api.fetchAll();
      await _cache.saveAll(models);
      return _remember(models.map((m) => m.toEntity()).toList(), fromCache: false);
    } on Failure {
      final cached = _cache.readAll();
      if (cached != null && cached.isNotEmpty) {
        return _remember(cached.map((m) => m.toEntity()).toList(), fromCache: true);
      }
      rethrow;
    }
  }

  CountriesResult _remember(List<Country> countries, {required bool fromCache}) {
    _memory = countries;
    _memoryFromCache = fromCache;
    return CountriesResult(countries, fromCache: fromCache);
  }

  @override
  Future<CountriesPage> searchCountries({
    String query = '',
    String languageCode = 'ru',
    WorldRegion? region,
    int page = 1,
    int pageSize = 20,
    bool forceRefresh = false,
  }) async {
    final result = await getAllCountries(forceRefresh: forceRefresh);
    final q = query.trim().toLowerCase();

    final filtered = result.countries.where((c) {
      if (region != null && c.region != region.apiName) return false;
      if (q.isEmpty) return true;
      return c.nameEn.toLowerCase().contains(q) ||
          c.nameRu.toLowerCase().contains(q) ||
          c.officialName.toLowerCase().contains(q) ||
          (c.capital?.toLowerCase().contains(q) ?? false) ||
          c.code.toLowerCase() == q;
    }).toList()
      ..sort(
        (a, b) => a
            .displayName(languageCode)
            .toLowerCase()
            .compareTo(b.displayName(languageCode).toLowerCase()),
      );

    final start = (page - 1) * pageSize;
    final end = start + pageSize;
    final items = start >= filtered.length
        ? const <Country>[]
        : filtered.sublist(start, end > filtered.length ? filtered.length : end);

    return CountriesPage(
      items: items,
      page: page,
      hasMore: end < filtered.length,
      total: filtered.length,
      fromCache: result.fromCache,
    );
  }

  @override
  Future<Country> getCountry(String code) async {
    final normalized = code.toUpperCase();
    // Справочник уже содержит все поля — если список загружен, сеть не нужна.
    final cached = _memory?.where((c) => c.code == normalized).firstOrNull;
    if (cached != null) return cached;
    try {
      final model = await _api.fetchByCode(normalized);
      await _cache.saveDetail(model);
      return model.toEntity();
    } on NotFoundFailure {
      rethrow;
    } on Failure {
      // Нет сети: сначала подробная карточка из кэша, потом краткие данные из списка.
      final detail = _cache.readDetail(normalized);
      if (detail != null) return detail.toEntity();

      final fromList = (_memory ?? _cache.readAll()?.map((m) => m.toEntity()).toList())
          ?.where((c) => c.code == normalized)
          .firstOrNull;
      if (fromList != null) return fromList;
      rethrow;
    }
  }

  @override
  Future<List<Country>> getCountriesByCodes(List<String> codes) async {
    if (codes.isEmpty) return const [];
    try {
      final all = (await getAllCountries()).countries;
      final byCode = {for (final c in all) c.code: c};
      return [for (final code in codes) ?byCode[code]];
    } on Failure {
      return const [];
    }
  }
}
