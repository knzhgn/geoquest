import 'dart:async';

import '../../core/error/failures.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/local/session_data_source.dart';

/// Локальная авторизация без сервера: проверяем форму и запоминаем
/// пользователя в SharedPreferences.
///
/// Используется в тестах и как запасной вариант, если Firebase
/// ещё не настроен. Основная реализация — FirebaseAuthRepository.
class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository(this._session);

  final SessionDataSource _session;
  final _changes = StreamController<AppUser?>.broadcast();

  static final _emailRegExp = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');

  @override
  AppUser? get currentUser {
    final s = _session.read();
    if (s == null) return null;
    return AppUser(id: s.id, email: s.email, name: s.name);
  }

  @override
  Stream<AppUser?> authStateChanges() => Stream.multi((controller) {
        controller.add(currentUser);
        final sub = _changes.stream.listen(controller.add);
        controller.onCancel = sub.cancel;
      });

  @override
  bool get supportsGoogle => false;

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      _save(email: email, password: password);

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String name,
  }) =>
      _save(email: email, password: password, name: name);

  Future<AppUser> _save({required String email, required String password, String? name}) async {
    final normalized = email.trim().toLowerCase();
    if (!_emailRegExp.hasMatch(normalized)) {
      throw const AuthFailure('Некорректный email');
    }
    if (password.length < 6) {
      throw const AuthFailure('Пароль должен быть не короче 6 символов');
    }
    final displayName = (name == null || name.trim().isEmpty)
        ? normalized.split('@').first
        : name.trim();
    final user = AppUser(id: 'local-$normalized', email: normalized, name: displayName);
    await _session.save(id: user.id, email: user.email, name: user.name);
    _changes.add(user);
    return user;
  }

  @override
  Future<AppUser> signInWithGoogle() async =>
      throw const AuthFailure('Вход через Google доступен после настройки Firebase');

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {
    await _session.clear();
    _changes.add(null);
  }
}
