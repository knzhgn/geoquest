import '../entities/quiz.dart';

/// История викторин.
abstract interface class QuizRepository {
  Future<void> saveResult(QuizResult result);

  /// Последние результаты, новые сверху.
  List<QuizResult> getHistory({int limit = 20});

  /// Лучший результат в процентах или null, если викторин ещё не было.
  int? bestPercent();
}
