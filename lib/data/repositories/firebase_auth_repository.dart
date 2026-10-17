import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/config/firebase_config.dart';
import '../../core/error/failures.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// Авторизация через Firebase Authentication:
/// email + пароль и вход через Google.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, GoogleSignIn? googleSignIn})
      : _auth = auth ?? FirebaseAuth.instance,
        _google = googleSignIn ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _google;
  Future<void>? _googleInit;

  static AppUser? _map(User? user) {
    if (user == null) return null;
    final email = user.email ?? '';
    final name = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : email.split('@').first;
    return AppUser(id: user.uid, email: email, name: name);
  }

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  /// userChanges(), а не authStateChanges(): срабатывает и при смене имени.
  @override
  Stream<AppUser?> authStateChanges() => _auth.userChanges().map(_map);

  @override
  bool get supportsGoogle => kIsWeb || defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      _guard(() async {
        final result = await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        return _map(result.user)!;
      });

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String name,
  }) =>
      _guard(() async {
        final result = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        final user = result.user!;
        if (name.trim().isNotEmpty) {
          await user.updateDisplayName(name.trim());
          await user.reload();
        }
        return _map(_auth.currentUser ?? user)!;
      });

  @override
  Future<AppUser> signInWithGoogle() => _guard(() async {
        if (kIsWeb) {
          // В браузере Firebase сам открывает окно Google.
          final result = await _auth.signInWithPopup(GoogleAuthProvider());
          return _map(result.user)!;
        }

        _googleInit ??= _google.initialize(
          serverClientId: FirebaseConfig.googleServerClientId.isEmpty
              ? null
              : FirebaseConfig.googleServerClientId,
        );
        await _googleInit;

        final account = await _google.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null) throw const AuthFailure('Google не вернул токен входа');

        final result = await _auth.signInWithCredential(
          GoogleAuthProvider.credential(idToken: idToken),
        );
        return _map(result.user)!;
      });

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> signOut() async {
    if (!kIsWeb && _googleInit != null) {
      try {
        await _google.signOut();
      } on Object {
        // Не мешаем выходу из Firebase, если Google уже отключён.
      }
    }
    await _auth.signOut();
  }

  /// Переводит ошибки Firebase и Google в понятные пользователю сообщения.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e.code));
    } on GoogleSignInException catch (e) {
      throw AuthFailure(
        e.code == GoogleSignInExceptionCode.canceled
            ? 'Вход через Google отменён'
            : 'Не удалось войти через Google (${e.code.name})',
      );
    }
  }

  static String _message(String code) => switch (code) {
        'invalid-email' => 'Некорректный email',
        'user-disabled' => 'Аккаунт заблокирован',
        'user-not-found' || 'wrong-password' || 'invalid-credential' =>
          'Неверный email или пароль',
        'email-already-in-use' => 'Этот email уже зарегистрирован — войдите',
        'weak-password' => 'Слишком простой пароль (минимум 6 символов)',
        'too-many-requests' => 'Слишком много попыток, попробуйте позже',
        'network-request-failed' => 'Нет подключения к интернету',
        'operation-not-allowed' => 'Этот способ входа не включён в Firebase Console',
        'popup-closed-by-user' || 'cancelled-popup-request' => 'Вход через Google отменён',
        _ => 'Ошибка входа ($code)',
      };
}
