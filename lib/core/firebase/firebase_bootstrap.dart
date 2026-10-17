import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

/// Инициализация Firebase.
///
/// Если `firebase_options.dart` ещё не сгенерирован (заглушка) или платформа
/// не поддерживается (например, Windows), приложение продолжает работать
/// в локальном режиме — без облака.
abstract final class FirebaseBootstrap {
  static bool _ready = false;

  static bool get isReady => _ready;

  static Future<bool> init() async {
    if (_ready) return true;
    try {
      final options = DefaultFirebaseOptions.currentPlatform;
      if (options.apiKey.startsWith('REPLACE')) {
        debugPrint('Firebase: firebase_options.dart — заглушка, локальный режим');
        return false;
      }
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: options);
      }
      _ready = true;
    } on Object catch (e) {
      debugPrint('Firebase недоступен: $e — локальный режим');
      _ready = false;
    }
    return _ready;
  }
}
