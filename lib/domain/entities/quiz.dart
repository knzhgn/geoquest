import 'package:equatable/equatable.dart';

import 'countries_page.dart';
import 'country.dart';

/// Типы вопросов викторины.
enum QuizType {
  /// Показываем флаг — надо угадать страну.
  flagToCountry,

  /// Показываем страну — надо выбрать столицу.
  countryToCapital,

  /// Показываем столицу — надо выбрать страну.
  capitalToCountry;

  static QuizType fromName(String? name) => QuizType.values.firstWhere(
        (t) => t.name == name,
        orElse: () => QuizType.flagToCountry,
      );
}

/// Параметры новой викторины (приходят из query-параметров маршрута).
class QuizConfig extends Equatable {
  const QuizConfig({
    this.type = QuizType.flagToCountry,
    this.region,
    this.questionCount = 10,
  });

  final QuizType type;

  /// null — весь мир.
  final WorldRegion? region;
  final int questionCount;

  @override
  List<Object?> get props => [type, region, questionCount];
}

/// Один вопрос: правильный ответ и 4 варианта (включая правильный).
class QuizQuestion extends Equatable {
  const QuizQuestion({required this.answer, required this.options});

  final Country answer;
  final List<Country> options;

  int get correctIndex => options.indexOf(answer);

  @override
  List<Object?> get props => [answer, options];
}

/// Итог пройденной викторины — сохраняется в историю.
class QuizResult extends Equatable {
  const QuizResult({
    required this.type,
    required this.region,
    required this.total,
    required this.correct,
    required this.finishedAt,
  });

  final QuizType type;
  final WorldRegion? region;
  final int total;
  final int correct;
  final DateTime finishedAt;

  /// Процент правильных ответов, 0..100.
  int get percent => total == 0 ? 0 : (correct * 100 / total).round();

  @override
  List<Object?> get props => [type, region, total, correct, finishedAt];
}
