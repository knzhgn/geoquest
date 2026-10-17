import 'dart:math';

import '../entities/country.dart';
import '../entities/quiz.dart';

/// Составляет вопросы викторины из списка стран.
///
/// Чистая бизнес-логика без Flutter — легко покрывается unit-тестами.
/// [Random] передаётся снаружи, чтобы в тестах результат был предсказуемым.
class QuizGenerator {
  QuizGenerator([Random? random]) : _random = random ?? Random();

  final Random _random;

  static const optionsPerQuestion = 4;

  List<QuizQuestion> generate({
    required List<Country> countries,
    required QuizConfig config,
  }) {
    // Для вопросов про столицы нужны страны, у которых столица есть.
    final needsCapital = config.type != QuizType.flagToCountry;
    final pool = countries
        .where((c) => !needsCapital || c.hasCapital)
        .toList();

    final candidates = config.region == null
        ? pool
        : pool.where((c) => c.region == config.region!.apiName).toList();

    if (candidates.length < optionsPerQuestion) return const [];

    final answers = [...candidates]..shuffle(_random);
    final count = min(config.questionCount, answers.length);

    return [
      for (final answer in answers.take(count))
        QuizQuestion(
          answer: answer,
          options: _optionsFor(answer, candidates, pool, config.type),
        ),
    ];
  }

  /// Неправильные варианты стараемся брать из того же региона —
  /// так вопрос сложнее и интереснее (Франция vs Бельгия, а не Франция vs Чили).
  List<Country> _optionsFor(
    Country answer,
    List<Country> candidates,
    List<Country> pool,
    QuizType type,
  ) {
    bool distinct(Country c, List<Country> chosen) {
      if (c.code == answer.code) return false;
      if (chosen.any((x) => x.code == c.code)) return false;
      // В вопросах про столицы варианты не должны совпадать по столице.
      if (type == QuizType.countryToCapital &&
          (c.capital == answer.capital ||
              chosen.any((x) => x.capital == c.capital))) {
        return false;
      }
      return true;
    }

    final sameRegion = candidates.where((c) => c.region == answer.region).toList()
      ..shuffle(_random);
    final others = [...pool]..shuffle(_random);

    final wrong = <Country>[];
    for (final c in [...sameRegion, ...others]) {
      if (wrong.length == optionsPerQuestion - 1) break;
      if (distinct(c, wrong)) wrong.add(c);
    }

    return [answer, ...wrong]..shuffle(_random);
  }
}
