import 'dart:async';
import 'dart:math';

import 'package:equatable/equatable.dart';

/// Одно измерение акселерометра, м/с² (с учётом силы тяжести).
class AccelerometerReading extends Equatable {
  const AccelerometerReading(this.x, this.y, this.z, this.time);

  final double x;
  final double y;
  final double z;
  final DateTime time;

  /// Перегрузка в g: телефон лежит на столе ≈ 1, резкий взмах > 2.5.
  double get gForce => sqrt(x * x + y * y + z * z) / ShakeDetector.gravity;

  @override
  List<Object?> get props => [x, y, z, time];
}

/// Распознаёт встряхивание телефона по потоку акселерометра.
///
/// Встряхивание = [requiredPeaks] пиков перегрузки выше [threshold]
/// за окно [window]. После срабатывания — пауза [cooldown], чтобы одно
/// встряхивание не открыло пять стран подряд. Чистый Dart — тестируется
/// без устройства.
class ShakeDetector {
  ShakeDetector({
    this.threshold = 2.5,
    this.requiredPeaks = 2,
    this.window = const Duration(milliseconds: 800),
    this.cooldown = const Duration(milliseconds: 1500),
  });

  static const gravity = 9.80665;

  final double threshold;
  final int requiredPeaks;
  final Duration window;
  final Duration cooldown;

  final _peaks = <DateTime>[];
  DateTime? _lastShake;

  /// Обрабатывает измерение; true — только что было встряхивание.
  bool add(AccelerometerReading reading) {
    final now = reading.time;
    if (_lastShake != null && now.difference(_lastShake!) < cooldown) return false;
    if (reading.gForce < threshold) return false;

    _peaks
      ..add(now)
      ..removeWhere((t) => now.difference(t) > window);
    if (_peaks.length < requiredPeaks) return false;

    _peaks.clear();
    _lastShake = now;
    return true;
  }

  /// Поток измерений → поток событий «встряхнули».
  Stream<void> detect(Stream<AccelerometerReading> readings) =>
      readings.where(add).map((_) {});

  void reset() {
    _peaks.clear();
    _lastShake = null;
  }
}
