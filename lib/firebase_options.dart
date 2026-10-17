// Конфигурация Firebase для проекта geoquest-knzhgn.
// Формат совпадает с файлом, который генерирует FlutterFire CLI
// (`flutterfire configure`). Ключи клиентские — их можно хранить
// в репозитории, доступ к данным ограничивают Security Rules.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions не настроены для $defaultTargetPlatform — '
          'запустите flutterfire configure.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAbe6ZosIzW49N3wTDNJqe3F7Lwnq3phSg',
    appId: '1:177259905783:web:906b4e4736105fce3549f2',
    messagingSenderId: '177259905783',
    projectId: 'geoquest-knzhgn',
    authDomain: 'geoquest-knzhgn.firebaseapp.com',
    storageBucket: 'geoquest-knzhgn.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyARzEAYHIqN077FXRWtiXuXfVlgwzYEvbM',
    appId: '1:177259905783:android:9d858758b7923bd33549f2',
    messagingSenderId: '177259905783',
    projectId: 'geoquest-knzhgn',
    storageBucket: 'geoquest-knzhgn.firebasestorage.app',
  );
}
