/// Имена Hive-боксов. Во всех боксах значения — JSON-строки:
/// так не нужны TypeAdapter'ы и кодогенерация, а формат легко читать.
abstract final class HiveBoxes {
  /// Кэш ответов API: список стран и карточки отдельных стран.
  static const cache = 'countries_cache';

  /// Избранные страны.
  static const favorites = 'favorites';

  /// История викторин.
  static const quizHistory = 'quiz_history';

  static const all = [cache, favorites, quizHistory];
}
