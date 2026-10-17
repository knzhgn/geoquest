import 'package:flutter/material.dart';

/// Material 3: светлая и тёмная темы из одного seed-цвета (океанский синий).
abstract final class AppTheme {
  static const seed = Color(0xFF1565C0);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
      ),
      chipTheme: const ChipThemeData(showCheckmark: false),
    );
  }
}

/// Цвета правильного/неправильного ответа в викторине.
abstract final class QuizColors {
  static Color correct(ColorScheme scheme) =>
      scheme.brightness == Brightness.light ? const Color(0xFF2E7D32) : const Color(0xFF81C784);

  static Color wrong(ColorScheme scheme) => scheme.error;
}

/// Брейкпоинты адаптивной вёрстки.
abstract final class Breakpoints {
  /// От этой ширины — планшетная раскладка (NavigationRail, сетка).
  static const medium = 600.0;

  /// От этой ширины — развёрнутая боковая панель.
  static const expanded = 1000.0;
}
