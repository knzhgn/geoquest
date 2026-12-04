import 'package:equatable/equatable.dart';

import '../services/shake_detector.dart';

/// Сведения об устройстве, полученные из нативного кода (Kotlin).
class DeviceInfo extends Equatable {
  const DeviceInfo({
    required this.manufacturer,
    required this.model,
    required this.osVersion,
    required this.sdkInt,
    this.batteryLevel,
    this.isCharging,
  });

  final String manufacturer;
  final String model;

  /// Версия Android, например «14».
  final String osVersion;
  final int sdkInt;

  /// Заряд батареи, 0–100; null — недоступно (эмулятор, web).
  final int? batteryLevel;
  final bool? isCharging;

  String get displayName =>
      model.toLowerCase().startsWith(manufacturer.toLowerCase()) ? model : '$manufacturer $model';

  @override
  List<Object?> get props => [manufacturer, model, osVersion, sdkInt, batteryLevel, isCharging];
}

/// Нативные возможности устройства (неделя 11).
abstract interface class DeviceRepository {
  /// Модель, версия ОС, батарея — через собственный MethodChannel.
  /// null — платформа не поддерживается (web, Windows).
  Future<DeviceInfo?> getDeviceInfo();

  /// Короткая вибрация через MethodChannel (Vibrator/VibratorManager).
  Future<void> vibrate(Duration duration);

  /// Поток акселерометра (sensors_plus). Пустой, если датчика нет.
  Stream<AccelerometerReading> accelerometer();
}
