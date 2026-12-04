import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/domain/services/shake_detector.dart';

void main() {
  final t0 = DateTime(2026, 12, 1, 12);

  /// Измерение с перегрузкой [g] через [ms] миллисекунд после t0.
  AccelerometerReading at(int ms, double g) =>
      AccelerometerReading(0, 0, g * ShakeDetector.gravity, t0.add(Duration(milliseconds: ms)));

  test('gForce телефона на столе ≈ 1', () {
    final r = AccelerometerReading(0, 0, 9.80665, t0);
    expect(r.gForce, closeTo(1, 1e-6));
  });

  test('спокойное положение — не встряхивание', () {
    final d = ShakeDetector();
    for (var i = 0; i < 50; i++) {
      expect(d.add(at(i * 20, 1.0)), isFalse);
    }
  });

  test('один пик — мало, второй пик в окне — встряхивание', () {
    final d = ShakeDetector();
    expect(d.add(at(0, 3)), isFalse);
    expect(d.add(at(200, 3.2)), isTrue);
  });

  test('пики дальше окна не складываются', () {
    final d = ShakeDetector(window: const Duration(milliseconds: 500));
    expect(d.add(at(0, 3)), isFalse);
    expect(d.add(at(900, 3)), isFalse);
    expect(d.add(at(1100, 3)), isTrue);
  });

  test('после срабатывания — пауза cooldown', () {
    final d = ShakeDetector(cooldown: const Duration(seconds: 1));
    d
      ..add(at(0, 3))
      ..add(at(100, 3));
    expect(d.add(at(300, 3)), isFalse);
    expect(d.add(at(500, 3)), isFalse);
    // Пауза прошла — снова нужно два пика.
    expect(d.add(at(1200, 3)), isFalse);
    expect(d.add(at(1300, 3)), isTrue);
  });

  test('reset сбрасывает накопленные пики и паузу', () {
    final d = ShakeDetector()..add(at(0, 3));
    d.reset();
    expect(d.add(at(100, 3)), isFalse);
  });

  test('detect превращает поток измерений в поток встряхиваний', () async {
    final d = ShakeDetector();
    final readings = Stream.fromIterable([
      at(0, 1),
      at(50, 3),
      at(100, 3), // встряхивание
      at(150, 3), // пауза
      at(3000, 3),
      at(3100, 3), // второе встряхивание
    ]);
    expect(await d.detect(readings).length, 2);
  });
}
