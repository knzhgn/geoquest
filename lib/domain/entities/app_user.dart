import 'package:equatable/equatable.dart';

/// Пользователь приложения.
///
/// Сейчас вход локальный; на неделе 8 эта же сущность будет
/// заполняться из Firebase Authentication.
class AppUser extends Equatable {
  const AppUser({required this.id, required this.email, required this.name});

  final String id;
  final String email;
  final String name;

  @override
  List<Object?> get props => [id, email, name];
}
