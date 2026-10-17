/// Ошибки, которые слой data отдаёт наверх.
///
/// Presentation не знает про Dio и Hive — он видит только эти классы
/// и по ним решает, какое сообщение показать пользователю.
sealed class Failure implements Exception {
  const Failure(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Нет интернета или истёк таймаут.
class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Нет подключения к интернету']);
}

/// Сервер ответил ошибкой (5xx, неожиданный формат и т.п.).
class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Ошибка сервера']);
}

/// Запрошенная страна не найдена (HTTP 404).
class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'Ничего не найдено']);
}

/// Нет ни сети, ни сохранённых данных.
class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Нет сохранённых данных']);
}

/// Ошибка входа: неверные данные формы.
class AuthFailure extends Failure {
  const AuthFailure(super.message);
}
