import '../../domain/entities/quiz.dart';

/// Все пути приложения в одном месте.
abstract final class Routes {
  static const login = '/login';
  static const home = '/home';
  static const countries = '/countries';
  static const favorites = '/favorites';
  static const quiz = '/quiz';
  static const settings = '/settings';
  static const stateDemo = '/settings/state-demo';
  static const map = '/map';

  /// Каталог с заранее выбранным регионом: /countries?region=Europe.
  static String countriesInRegion(String apiRegion) =>
      Uri(path: countries, queryParameters: {'region': apiRegion}).toString();

  /// Карточка страны внутри вкладки «Страны»: /countries/KAZ.
  static String countryDetail(String code) => '$countries/$code';

  /// Карточка страны внутри вкладки «Избранное»: /favorites/KAZ.
  static String favoriteDetail(String code) => '$favorites/$code';

  /// Карта мира, при необходимости — с выбранной страной: /map?focus=KAZ.
  static String mapFocused([String? code]) => code == null ? map : '$map?focus=$code';

  /// Игра: /quiz/play?type=flagToCountry&region=Europe&count=10.
  static String quizPlay(QuizConfig config) => Uri(
        path: '$quiz/play',
        queryParameters: {
          'type': config.type.name,
          'count': '${config.questionCount}',
          if (config.region != null) 'region': config.region!.apiName,
        },
      ).toString();
}
