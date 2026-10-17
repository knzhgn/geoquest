import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Настройки приложения в SharedPreferences: простые пары ключ–значение,
/// которые должны пережить перезапуск.
class SettingsDataSource {
  SettingsDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const _themeKey = 'settings.theme_mode';
  static const _languageKey = 'settings.language';
  static const _quizLengthKey = 'settings.quiz_length';

  ThemeMode get themeMode => ThemeMode.values.firstWhere(
        (m) => m.name == _prefs.getString(_themeKey),
        orElse: () => ThemeMode.system,
      );

  Future<void> setThemeMode(ThemeMode mode) => _prefs.setString(_themeKey, mode.name);

  String get languageCode => _prefs.getString(_languageKey) ?? 'ru';

  Future<void> setLanguageCode(String code) => _prefs.setString(_languageKey, code);

  int get quizLength => _prefs.getInt(_quizLengthKey) ?? 10;

  Future<void> setQuizLength(int value) => _prefs.setInt(_quizLengthKey, value);
}
