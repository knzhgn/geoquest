import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../../models/country_model.dart';

/// Кэш ответа API со списком стран в Hive.
///
/// Хранит полный список стран (с временем сохранения) и
/// подробные карточки стран, которые пользователь открывал.
class CountryCacheDataSource {
  CountryCacheDataSource(this._box);

  final Box<String> _box;

  static const _allKey = 'all';
  static const _allSavedAtKey = 'all_saved_at';
  static String _detailKey(String code) => 'detail_$code';

  Future<void> saveAll(List<CountryModel> countries) async {
    await _box.put(_allKey, jsonEncode([for (final c in countries) c.toJson()]));
    await _box.put(_allSavedAtKey, DateTime.now().toIso8601String());
  }

  /// null — кэша нет или он повреждён.
  List<CountryModel>? readAll() {
    final raw = _box.get(_allKey);
    if (raw == null) return null;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final item in list) CountryModel.fromJson(item as Map<String, dynamic>),
      ];
    } on Object {
      return null;
    }
  }

  DateTime? get allSavedAt {
    final raw = _box.get(_allSavedAtKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> saveDetail(CountryModel country) =>
      _box.put(_detailKey(country.cca3), jsonEncode(country.toJson()));

  CountryModel? readDetail(String code) {
    final raw = _box.get(_detailKey(code));
    if (raw == null) return null;
    try {
      return CountryModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }
}
