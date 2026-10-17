import 'dart:convert';

import 'package:hive_ce/hive.dart';

/// Избранные страны в Hive: ключ — код страны, значение — JSON страны.
/// Храним страну целиком, чтобы избранное открывалось без интернета.
class FavoritesDataSource {
  FavoritesDataSource(this._box);

  final Box<String> _box;

  List<Map<String, dynamic>> readAll() {
    final result = <Map<String, dynamic>>[];
    for (final raw in _box.values) {
      try {
        result.add(jsonDecode(raw) as Map<String, dynamic>);
      } on Object {
        // Повреждённую запись просто пропускаем.
      }
    }
    return result;
  }

  bool contains(String code) => _box.containsKey(code);

  Future<void> put(String code, Map<String, dynamic> json) =>
      _box.put(code, jsonEncode(json));

  Future<void> remove(String code) => _box.delete(code);
}
