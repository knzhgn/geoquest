import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/error/failures.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthState extends Equatable {
  const AuthState({this.user, this.isSubmitting = false, this.error, this.info});

  final AppUser? user;
  final bool isSubmitting;
  final String? error;

  /// Информационное сообщение (например, «письмо отправлено»).
  final String? info;

  bool get isAuthenticated => user != null;

  @override
  List<Object?> get props => [user, isSubmitting, error, info];
}

/// Состояние авторизации. Подписан на поток репозитория (Firebase
/// userChanges), поэтому вход на другом экране, выход и восстановление
/// сессии при запуске отражаются автоматически. GoRouter слушает этот
/// Cubit и делает redirect.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(AuthState(user: _repository.currentUser)) {
    _sub = _repository.authStateChanges().listen((user) {
      if (user != state.user) emit(AuthState(user: user));
    });
  }

  final AuthRepository _repository;
  late final StreamSubscription<AppUser?> _sub;

  bool get supportsGoogle => _repository.supportsGoogle;

  Future<void> signIn({required String email, required String password}) =>
      _run(() => _repository.signIn(email: email, password: password));

  Future<void> signUp({required String email, required String password, required String name}) =>
      _run(() => _repository.signUp(email: email, password: password, name: name));

  Future<void> signInWithGoogle() => _run(_repository.signInWithGoogle);

  Future<void> sendPasswordReset(String email) async {
    if (email.trim().isEmpty) {
      emit(const AuthState(error: 'Введите email, чтобы восстановить пароль'));
      return;
    }
    try {
      await _repository.sendPasswordReset(email);
      emit(AuthState(info: 'Письмо для сброса пароля отправлено на ${email.trim()}'));
    } on Failure catch (e) {
      emit(AuthState(error: e.message));
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
    emit(const AuthState());
  }

  Future<void> _run(Future<AppUser> Function() action) async {
    emit(AuthState(user: state.user, isSubmitting: true));
    try {
      final user = await action();
      emit(AuthState(user: user));
    } on Failure catch (e) {
      emit(AuthState(error: e.message));
    }
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
