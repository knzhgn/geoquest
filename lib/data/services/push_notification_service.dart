import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../core/config/firebase_config.dart';
import '../datasources/remote/user_firestore_data_source.dart';

/// Входящее push-сообщение в удобном для UI виде.
class PushMessage {
  const PushMessage({required this.title, required this.body, this.countryCode});

  final String title;
  final String body;

  /// Если в data есть `country` (например, KAZ) — по нажатию открываем страну.
  final String? countryCode;

  factory PushMessage.fromRemote(RemoteMessage m) => PushMessage(
        title: m.notification?.title ?? 'GeoQuest',
        body: m.notification?.body ?? '',
        countryCode: (m.data['country'] as String?)?.toUpperCase(),
      );
}

/// Push-уведомления через Firebase Cloud Messaging.
///
/// * запрашивает разрешение (Android 13+, iOS, web);
/// * получает FCM-токен и сохраняет его в Firestore у пользователя;
/// * подписывает устройство на тему «Страна дня»;
/// * сообщения на открытом приложении показывает внутри приложения,
///   нажатие на уведомление открывает нужную страну.
class PushNotificationService {
  PushNotificationService({required UserCloudStore cloud, FirebaseMessaging? messaging})
      : _cloud = cloud,
        _messaging = messaging ?? FirebaseMessaging.instance;

  final UserCloudStore _cloud;
  final FirebaseMessaging _messaging;

  /// Текущий токен устройства — показывается в настройках, чтобы
  /// отправить тестовое сообщение из Firebase Console.
  final token = ValueNotifier<String?>(null);

  final _foreground = StreamController<PushMessage>.broadcast();
  final _opened = StreamController<PushMessage>.broadcast();

  /// Сообщения, пришедшие при открытом приложении.
  Stream<PushMessage> get foregroundMessages => _foreground.stream;

  /// Пользователь нажал на уведомление.
  Stream<PushMessage> get openedMessages => _opened.stream;

  bool _started = false;
  String? _uid;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      final settings = await _messaging.requestPermission();
      debugPrint('FCM: разрешение ${settings.authorizationStatus}');

      if (kIsWeb && FirebaseConfig.webVapidKey.isEmpty) {
        debugPrint('FCM: для web нужен VAPID-ключ (FirebaseConfig.webVapidKey)');
      } else {
        token.value = await _messaging.getToken(
          vapidKey: kIsWeb ? FirebaseConfig.webVapidKey : null,
        );
        debugPrint('FCM token: ${token.value}');
      }
      _messaging.onTokenRefresh.listen((t) {
        token.value = t;
        _saveToken();
      });

      if (!kIsWeb) {
        await _messaging.subscribeToTopic(FirebaseConfig.countryOfTheDayTopic);
      }

      FirebaseMessaging.onMessage
          .listen((m) => _foreground.add(PushMessage.fromRemote(m)));
      FirebaseMessaging.onMessageOpenedApp
          .listen((m) => _opened.add(PushMessage.fromRemote(m)));

      // Приложение было закрыто и запущено нажатием на уведомление.
      final initial = await _messaging.getInitialMessage();
      if (initial != null) {
        // Даём роутеру построиться, затем открываем страну.
        Future<void>.delayed(
          const Duration(milliseconds: 500),
          () => _opened.add(PushMessage.fromRemote(initial)),
        );
      }
      await _saveToken();
    } on Object catch (e) {
      debugPrint('FCM недоступен: $e');
    }
  }

  /// Привязать токен к пользователю (вызывается после входа).
  Future<void> attachUser(String? uid) async {
    _uid = uid;
    await _saveToken();
  }

  Future<void> _saveToken() async {
    final uid = _uid;
    final t = token.value;
    if (uid == null || t == null) return;
    try {
      await _cloud.addFcmToken(uid, t);
    } on Object catch (e) {
      debugPrint('FCM: не удалось сохранить токен: $e');
    }
  }
}
