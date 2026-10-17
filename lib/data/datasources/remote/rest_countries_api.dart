import 'package:dio/dio.dart';

import '../../../core/error/failures.dart';
import '../../models/country_model.dart';

/// Клиент открытого API REST Countries (https://restcountries.com).
///
/// Ключ не нужен. Все ошибки Dio переводятся в [Failure],
/// чтобы верхние слои не зависели от сетевой библиотеки.
class RestCountriesApi {
  RestCountriesApi(this._dio);

  final Dio _dio;

  static const baseUrl = 'https://restcountries.com/v3.1';

  /// Для /all API требует явно перечислить поля (не больше 10).
  static const listFields =
      'name,cca3,capital,region,population,area,flags,latlng,languages,translations';

  static Dio createDio() => Dio(
        BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
          responseType: ResponseType.json,
        ),
      );

  /// Все страны (краткие данные для списка и викторин).
  Future<List<CountryModel>> fetchAll() async {
    final data = await _get('/all', query: {'fields': listFields});
    if (data is! List) throw const ServerFailure('Неожиданный формат ответа');
    return _parse(
      () => data
          .whereType<Map<String, dynamic>>()
          .map(CountryModel.fromJson)
          .toList(),
    );
  }

  /// Полные данные одной страны по коду alpha-3.
  Future<CountryModel> fetchByCode(String code) async {
    final data = await _get('/alpha/$code');
    // v3.1 возвращает массив из одного элемента, но на всякий случай
    // поддерживаем и объект.
    final json = switch (data) {
      [final first, ...] => first,
      Map<String, dynamic>() => data,
      _ => null,
    };
    if (json is! Map<String, dynamic>) throw const NotFoundFailure();
    return _parse(() => CountryModel.fromJson(json));
  }

  /// Если сервер прислал JSON не той структуры, fromJson бросит TypeError —
  /// превращаем его в понятную ошибку.
  T _parse<T>(T Function() parse) {
    try {
      return parse();
    } on TypeError {
      throw const ServerFailure('Не удалось разобрать ответ сервера');
    }
  }

  Future<dynamic> _get(String path, {Map<String, dynamic>? query}) async {
    try {
      final response = await _dio.get<dynamic>(path, queryParameters: query);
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
