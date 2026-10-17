/// Форматирование чисел без пакета intl: 19 397 998, 2,7 млн и т.п.
abstract final class Formatters {
  /// 19397998 → «19 397 998».
  static String grouped(num value) {
    final digits = value.round().abs().toString();
    final buffer = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  /// Короткая запись: 1,4 млрд / 19,4 млн / 850 тыс.
  static String compact(num value, {String languageCode = 'ru'}) {
    final ru = languageCode == 'ru';
    String fmt(double v, String ruUnit, String enUnit) {
      final text = v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
      final local = ru ? text.replaceAll('.', ',') : text;
      return '$local ${ru ? ruUnit : enUnit}';
    }

    final v = value.toDouble();
    if (v >= 1e9) return fmt(v / 1e9, 'млрд', 'B');
    if (v >= 1e6) return fmt(v / 1e6, 'млн', 'M');
    if (v >= 1e3) return fmt(v / 1e3, 'тыс.', 'K');
    return v.toStringAsFixed(0);
  }

  /// 51.1694 → «51.17° N».
  static String coordinate(double value, {required bool isLatitude}) {
    final hemisphere = isLatitude ? (value >= 0 ? 'N' : 'S') : (value >= 0 ? 'E' : 'W');
    return '${value.abs().toStringAsFixed(2)}° $hemisphere';
  }
}
