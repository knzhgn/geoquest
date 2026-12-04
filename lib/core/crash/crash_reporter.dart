import 'dart:ui';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Отчёты о сбоях (неделя 14).
///
/// Экраны знают только этот интерфейс: в Android-сборке с Firebase —
/// Crashlytics, в web, на Windows и в тестах — заглушка.
abstract interface class CrashReporter {
  bool get enabled;

  /// Отправить нефатальную тестовую ошибку.
  Future<void> recordTestError();

  /// Намеренно уронить приложение (проверка фатальных сбоев).
  void crash();

  /// Привязать отчёты к пользователю (uid Firebase), null — выход.
  Future<void> setUser(String? uid);
}

class NoopCrashReporter implements CrashReporter {
  const NoopCrashReporter();

  @override
  bool get enabled => false;

  @override
  Future<void> recordTestError() async {}

  @override
  void crash() {}

  @override
  Future<void> setUser(String? uid) async {}
}

class FirebaseCrashReporter implements CrashReporter {
  FirebaseCrashReporter([FirebaseCrashlytics? crashlytics])
      : _crashlytics = crashlytics ?? FirebaseCrashlytics.instance;

  final FirebaseCrashlytics _crashlytics;

  /// Перехватывает все необработанные ошибки и отправляет их в Crashlytics.
  Future<void> install() async {
    await _crashlytics.setCrashlyticsCollectionEnabled(true);
    await _crashlytics.setCustomKey('build_mode', kReleaseMode ? 'release' : 'debug');
    // Ошибки фреймворка (build/layout/paint) — фатальные для отчёта.
    FlutterError.onError = _crashlytics.recordFlutterFatalError;
    // Асинхронные ошибки вне фреймворка.
    PlatformDispatcher.instance.onError = (error, stack) {
      _crashlytics.recordError(error, stack, fatal: true);
      return true;
    };
  }

  @override
  bool get enabled => true;

  @override
  Future<void> recordTestError() async {
    await _crashlytics.log('Тестовая ошибка из Настроек');
    await _crashlytics.recordError(
      StateError('GeoQuest: тестовая нефатальная ошибка Crashlytics'),
      StackTrace.current,
      reason: 'Проверка подключения Crashlytics (неделя 14)',
    );
    await _crashlytics.sendUnsentReports();
  }

  @override
  void crash() {
    _crashlytics.crash();
  }

  @override
  Future<void> setUser(String? uid) => _crashlytics.setUserIdentifier(uid ?? '');
}
