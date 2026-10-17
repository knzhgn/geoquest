import 'package:dio/dio.dart';

import '../../../core/error/failures.dart';
import '../../models/country_model.dart';

/// Сетевой источник данных о странах (без API-ключей, с CORS — работает
/// и на телефоне, и в браузере).
///
/// * Справочник стран — открытый датасет mledoze/countries
///   (тот же формат, на котором был построен REST Countries v3) через CDN jsDelivr.
///   REST Countries v3.1 с октября 2026 отключён и требует ключ для v5.
/// * Население — открытый REST API Всемирного банка (индикатор SP.POP.TOTL).
/// * Флаги — flagcdn.com по двухбуквенному коду страны.
///
/// Оба ответа объединяются по коду alpha-3 и приводятся к формату
/// [CountryModel] (поля `flags` и `population` добавляются здесь).
class CountriesApi {
  CountriesApi(this._dio);

  final Dio _dio;

  static const countriesUrl =
      'https://cdn.jsdelivr.net/gh/mledoze/countries@master/countries.json';
  static const populationUrl =
      'https://api.worldbank.org/v2/country/all/indicator/SP.POP.TOTL';

  static Dio createDio() => Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
          responseType: ResponseType.json,
        ),
      );

  /// Все страны с населением и ссылками на флаги.
  Future<List<CountryModel>> fetchAll() async {
    // Два запроса параллельно; население — необязательное дополнение.
    final countriesFuture = _get(countriesUrl);
    final populationFuture = fetchPopulation().catchError((Object _) => <String, int>{});

    final data = await countriesFuture;
    final population = await populationFuture;
    if (data is! List) throw const ServerFailure('Неожиданный формат ответа');

    return _parse(
      () => [
        for (final raw in data.whereType<Map<String, dynamic>>())
          CountryModel.fromJson(enrich(raw, population)),
      ],
    );
  }

  /// Одна страна по коду alpha-3 (из того же справочника).
  Future<CountryModel> fetchByCode(String code) async {
    final all = await fetchAll();
    for (final country in all) {
      if (country.cca3 == code.toUpperCase()) return country;
    }
    throw const NotFoundFailure('Страна не найдена');
  }

  /// Население по кодам alpha-3: последнее известное значение (mrnev=1).
  Future<Map<String, int>> fetchPopulation() async {
    final data = await _get(
      populationUrl,
      query: {'format': 'json', 'mrnev': '1', 'per_page': '400'},
    );
    // Ответ Всемирного банка: [meta, [записи...]]
    if (data is! List || data.length < 2 || data[1] is! List) return {};
    return {
      for (final row in (data[1] as List).whereType<Map<String, dynamic>>())
        if (row['countryiso3code'] is String && row['value'] is num)
          row['countryiso3code'] as String: (row['value'] as num).toInt(),
    };
  }

  /// Дополняет запись справочника полями, которых в нём нет.
  static Map<String, dynamic> enrich(Map<String, dynamic> raw, Map<String, int> population) {
    final cca2 = (raw['cca2'] as String? ?? '').toLowerCase();
    final cca3 = raw['cca3'] as String? ?? '';
    final subregion = raw['subregion'];
    return {
      ...raw,
      if (subregion is String && subregion.isEmpty) 'subregion': null,
      'population': population[cca3] ?? 0,
      'flags': {
        'png': 'https://flagcdn.com/w320/$cca2.png',
        'svg': 'https://flagcdn.com/$cca2.svg',
      },
    };
  }

  /// Если пришёл JSON не той структуры, fromJson бросит TypeError —
  /// превращаем его в понятную ошибку.
  T _parse<T>(T Function() parse) {
    try {
      return parse();
    } on TypeError {
      throw const ServerFailure('Не удалось разобрать ответ сервера');
    }
  }

  Future<dynamic> _get(String url, {Map<String, dynamic>? query}) async {
    try {
      final response = await _dio.get<dynamic>(url, queryParameters: query);
      return response.data;
    } on DioException catch (e) {
      throw _mapError(e);
    } on FormatException {
      throw const ServerFailure('Не удалось разобрать ответ сервера');
    }
  }

  Failure _mapError(DioException e) => switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          const NetworkFailure('Сервер не отвечает, попробуйте позже'),
        DioExceptionType.badResponse => e.response?.statusCode == 404
            ? const NotFoundFailure('Страна не найдена')
            : ServerFailure('Ошибка сервера (${e.response?.statusCode ?? 0})'),
        // connectionError, cancel, badCertificate, unknown и новые типы Dio.
        _ => const NetworkFailure(),
      };
}
