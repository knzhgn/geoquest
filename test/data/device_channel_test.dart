import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/data/datasources/native/device_channel.dart';
import 'package:geoquest/domain/repositories/device_repository.dart';
import 'package:geoquest/domain/services/shake_detector.dart';

/// Проверяем Dart-сторону собственного MethodChannel: подменяем нативный
/// обработчик (MainActivity.kt) тестовым и смотрим, что уходит и что приходит.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(DeviceChannel.channelName);
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  void mockNative(Object? Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return handler(call);
    });
  }

  setUp(calls.clear);
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('getDeviceInfo собирает модель, версию ОС и батарею', () async {
    mockNative((call) => switch (call.method) {
          'getDeviceInfo' => {
              'manufacturer': 'Samsung',
              'model': 'SM-A546E',
              'osVersion': '14',
              'sdkInt': 34,
            },
          'getBatteryLevel' => 87,
          'isCharging' => true,
          _ => null,
        });

    final info = await DeviceChannel().getDeviceInfo();

    expect(
      info,
      const DeviceInfo(
        manufacturer: 'Samsung',
        model: 'SM-A546E',
        osVersion: '14',
        sdkInt: 34,
        batteryLevel: 87,
        isCharging: true,
      ),
    );
    expect(info!.displayName, 'Samsung SM-A546E');
    expect(calls.map((c) => c.method), ['getDeviceInfo', 'getBatteryLevel', 'isCharging']);
  });

  test('батарея недоступна (UNAVAILABLE) → batteryLevel = null', () async {
    mockNative((call) {
      if (call.method == 'getBatteryLevel' || call.method == 'isCharging') {
        throw PlatformException(code: 'UNAVAILABLE');
      }
      return {'manufacturer': 'Google', 'model': 'Google Pixel 8', 'osVersion': '15', 'sdkInt': 35};
    });

    final info = await DeviceChannel().getDeviceInfo();

    expect(info!.batteryLevel, isNull);
    expect(info.isCharging, isNull);
    // Модель уже начинается с производителя — не дублируем.
    expect(info.displayName, 'Google Pixel 8');
  });

  test('нет нативного обработчика (web, Windows) → null без исключения', () async {
    expect(await DeviceChannel().getDeviceInfo(), isNull);
  });

  test('ошибка getDeviceInfo → null', () async {
    mockNative((_) => throw PlatformException(code: 'ERROR', message: 'boom'));
    expect(await DeviceChannel().getDeviceInfo(), isNull);
  });

  test('vibrate передаёт длительность в миллисекундах', () async {
    mockNative((_) => null);
    await DeviceChannel().vibrate(const Duration(milliseconds: 250));
    expect(calls.single.method, 'vibrate');
    expect(calls.single.arguments, {'ms': 250});
  });

  test('vibrate без нативной части не падает', () async {
    await expectLater(DeviceChannel().vibrate(const Duration(milliseconds: 10)), completes);
  });

  test('accelerometer берёт поток из источника', () async {
    final reading = AccelerometerReading(1, 2, 3, DateTime(2026));
    final channel = DeviceChannel(accelerometerSource: () => Stream.value(reading));
    expect(await channel.accelerometer().first, reading);
  });
}
