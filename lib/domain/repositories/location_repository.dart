import '../entities/geo_point.dart';

/// Результат запроса геопозиции. Отказ в разрешении — не исключение,
/// а обычный сценарий, поэтому он описан отдельными классами.
sealed class LocationResult {
  const LocationResult();
}

class LocationFound extends LocationResult {
  const LocationFound(this.point);

  final GeoPoint point;
}

/// Пользователь отказал. [permanently] — «больше не спрашивать»:
/// диалог системы уже не появится, помогут только настройки приложения.
class LocationPermissionDenied extends LocationResult {
  const LocationPermissionDenied({this.permanently = false});

  final bool permanently;
}

/// На устройстве выключена геолокация (GPS).
class LocationServiceDisabled extends LocationResult {
  const LocationServiceDisabled();
}

/// Не удалось определить (таймаут, нет сигнала и т.п.).
class LocationUnavailable extends LocationResult {
  const LocationUnavailable([this.reason = '']);

  final String reason;
}

/// Контракт получения геопозиции. Реализация — в слое data (geolocator),
/// в тестах подставляется мок.
abstract interface class LocationRepository {
  /// Проверяет службу и разрешение (при необходимости спрашивает) и
  /// возвращает текущую позицию.
  Future<LocationResult> getCurrentLocation();

  /// Открыть настройки приложения (после «больше не спрашивать»).
  Future<bool> openAppSettings();

  /// Открыть системные настройки геолокации.
  Future<bool> openLocationSettings();
}
