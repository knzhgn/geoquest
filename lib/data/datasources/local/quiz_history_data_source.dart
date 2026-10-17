import 'dart:convert';

import 'package:hive_ce/hive.dart';

/// История викторин в Hive. Ключ — время окончания (ISO-8601),
/// поэтому записи естественно сортируются по времени.
class QuizHistoryDataSource {
  QuizHistoryDataSource(this._box);

  final Box<String> _box;

  Future<void> add(Map<String, dynamic> json) =>
      _box.put(json['finishedAt'] as String, jsonEncode(json));

  List<Map<String, dynamic>> readAll() {
    final keys = _box.keys.cast<String>().toList()..sort((a, b) => b.compareTo(a));
    final result = <Map<String, dynamic>>[];
    for (final key in keys) {
      final raw = _box.get(key);
      if (raw == null) continue;
      try {
        result.add(jsonDecode(raw) as Map<String, dynamic>);
      } on Object {
        // пропускаем повреждённую запись
      }
    }
    return result;
  }

  Future<void> clear() => _box.clear().then((_) {});
}
