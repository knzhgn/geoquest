import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../../domain/repositories/device_repository.dart';
import '../../../domain/services/shake_detector.dart';

/// Собственный Platform Channel (неделя 11).
///
/// Dart ⇄ Kotlin: `MethodChannel('kz.almau.geoquest/device')`.
/// Обработчик на стороне Android — `android/app/src/main/kotlin/kz/almau/geoquest/MainActivity.kt`.
///
/// | Метод            | Аргументы  | Ответ                                    |
/// |------------------|------------|------------------------------------------|
/// | getDeviceInfo    | —          | Map: manufacturer, model, osVersion, sdkInt |
/// | getBatteryLevel  | —          | int 0–100 или ошибка UNAVAILABLE         |
/// | isCharging       | —          | bool                                     |
/// | vibrate          | {ms: int}  | null                                     |
class DeviceChannel implements DeviceRepository {
  DeviceChannel({
    MethodChannel channel = const MethodChannel(channelName),
    Stream<AccelerometerReading> Function()? accelerometerSource,
  })  : _channel = channel,
        _accelerometerSource = accelerometerSource ?? _sensorsPlusAccelerometer;

  static const channelName = 'kz.almau.geoquest/device';

  final MethodChannel _channel;
  final Stream<AccelerometerReading> Function() _accelerometerSource;

  @override
  Future<DeviceInfo?> getDeviceInfo() async {
    try {
      final info = await _channel.invokeMapMethod<String, Object?>('getDeviceInfo');
      if (info == null) return null;
      return DeviceInfo(
        manufacturer: info['manufacturer'] as String? ?? '',
        model: info['model'] as String? ?? '',
        osVersion: info['osVersion'] as String? ?? '',
        sdkInt: info['sdkInt'] as int? ?? 0,
        batteryLevel: await _batteryLevel(),
        isCharging: await _isCharging(),
      );
    } on MissingPluginException {
      // Web, Windows, тесты без обработчика — канала нет.
      return null;
    } on PlatformException catch (e) {
      debugPrint('DeviceChannel.getDeviceInfo: ${e.code} ${e.message}');
      return null;
    }
  }

  Future<int?> _batteryLevel() async {
    try {
      return await _channel.invokeMethod<int>('getBatteryLevel');
    } on PlatformException {
      return null; // UNAVAILABLE — например, на эмуляторе без батареи.
    }
  }

  Future<bool?> _isCharging() async {
    try {
      return await _channel.invokeMethod<bool>('isCharging');
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> vibrate(Duration duration) async {
    try {
      await _channel.invokeMethod<void>('vibrate', {'ms': duration.inMilliseconds});
    } on MissingPluginException {
      // Нет нативной части — просто без вибрации.
    } on PlatformException catch (e) {
      debugPrint('DeviceChannel.vibrate: ${e.code} ${e.message}');
    }
  }

  @override
  Stream<AccelerometerReading> accelerometer() => _accelerometerSource();

  static Stream<AccelerometerReading> _sensorsPlusAccelerometer() {
    if (kIsWeb) return const Stream.empty();
    return accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
        .map((e) => AccelerometerReading(e.x, e.y, e.z, DateTime.now()))
        // Нет датчика (часть эмуляторов) — не падаем, просто нет событий.
        .handleError((Object e) => debugPrint('Акселерометр недоступен: $e'));
  }
}
