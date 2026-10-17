import 'package:flutter/material.dart';

import '../../core/localization/strings.dart';
import '../../data/datasources/local/settings_data_source.dart';

/// Настройки приложения на Provider (ChangeNotifier).
///
/// Почему Provider, а не BLoC: состояние простое (три значения),
/// событий нет — достаточно notifyListeners() после изменения.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._storage)
      : _themeMode = _storage.themeMode,
        _languageCode = _storage.languageCode,
        _quizLength = _storage.quizLength;

  final SettingsDataSource _storage;

  ThemeMode _themeMode;
  String _languageCode;
  int _quizLength;

  static const supportedQuizLengths = [5, 10, 15, 20];

  ThemeMode get themeMode => _themeMode;
  String get languageCode => _languageCode;
  int get quizLength => _quizLength;
  Strings get strings => Strings(_languageCode);

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _storage.setThemeMode(mode);
  }

  Future<void> setLanguage(String code) async {
    if (code == _languageCode) return;
    _languageCode = code;
    notifyListeners();
    await _storage.setLanguageCode(code);
  }

  Future<void> setQuizLength(int value) async {
    if (value == _quizLength) return;
    _quizLength = value;
    notifyListeners();
    await _storage.setQuizLength(value);
  }
}
