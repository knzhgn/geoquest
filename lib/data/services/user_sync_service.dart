import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/remote/user_firestore_data_source.dart';
import '../repositories/favorites_repository_impl.dart';
import '../repositories/quiz_repository_impl.dart';
import 'push_notification_service.dart';

/// Синхронизация данных пользователя с Firestore.
///
/// Слушает вход/выход:
/// * вход — профиль в `users/{uid}`, слияние избранного и истории
///   викторин с облаком, привязка FCM-токена;
/// * выход — локальные данные прошлого пользователя удаляются с устройства.
class UserSyncService {
  UserSyncService({
    required AuthRepository auth,
    required UserCloudStore cloud,
    required FavoritesRepositoryImpl favorites,
    required QuizRepositoryImpl quiz,
    PushNotificationService? push,
  })  : _auth = auth,
        _cloud = cloud,
        _favorites = favorites,
        _quiz = quiz,
        _push = push;

  final AuthRepository _auth;
  final UserCloudStore _cloud;
  final FavoritesRepositoryImpl _favorites;
  final QuizRepositoryImpl _quiz;
  final PushNotificationService? _push;

  StreamSubscription<AppUser?>? _sub;
  String? _syncedUid;

  void start() {
    _sub ??= _auth.authStateChanges().listen(_onUser);
  }

  Future<void> _onUser(AppUser? user) async {
    if (user == null) {
      if (_syncedUid != null) {
        _syncedUid = null;
        await _favorites.clearLocal();
        await _quiz.clearLocal();
      }
      await _push?.attachUser(null);
      return;
    }
    if (_syncedUid == user.id) return;
    _syncedUid = user.id;
    try {
      // Запись без await: офлайн Firestore ждёт сеть, а синхронизация — нет.
      unawaited(_cloud
          .upsertProfile(uid: user.id, name: user.name, email: user.email)
          .catchError((Object _) {}));
      unawaited(_push?.attachUser(user.id));
      await _favorites.syncWithCloud(user.id);
      await _quiz.syncWithCloud(user.id);
    } on Object catch (e) {
      // Нет сети — не страшно: Firestore досинхронизирует записи позже.
      debugPrint('Синхронизация не удалась: $e');
    }
  }

  Future<void> dispose() async {
    await _sub?.cancel();
  }
}
