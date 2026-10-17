import '../entities/app_user.dart';

/// Авторизация.
///
/// Основная реализация — [FirebaseAuthRepository] (email/пароль и Google).
/// [LocalAuthRepository] используется в тестах и как запасной вариант,
/// пока Firebase не настроен (нет `firebase_options.dart`).
abstract interface class AuthRepository {
  AppUser? get currentUser;

  /// Поток: пользователь вошёл / вышел. GoRouter и синхронизация данных
  /// подписаны на него.
  Stream<AppUser?> authStateChanges();

  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> signUp({
    required String email,
    required String password,
    required String name,
  });

  Future<AppUser> signInWithGoogle();

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();

  /// Доступен ли вход через Google на этой платформе / конфигурации.
  bool get supportsGoogle;
}
