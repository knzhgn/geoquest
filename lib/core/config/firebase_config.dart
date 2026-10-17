/// Настройки Firebase, которых нет в `firebase_options.dart`.
abstract final class FirebaseConfig {
  /// Web client ID (OAuth 2.0, тип «Web application») из Google Cloud /
  /// Firebase → Authentication → Sign-in method → Google → Web SDK configuration.
  ///
  /// Нужен для входа через Google на Android (Credential Manager выдаёт
  /// idToken именно для этого клиента).
  static const googleServerClientId =
      '177259905783-t78ck5gn2bv3s1m5bcvsr9qcg2b7mjmd.apps.googleusercontent.com';

  /// VAPID-ключ для push в браузере (Firebase → Project settings →
  /// Cloud Messaging → Web Push certificates). Пусто — push в web выключен.
  static const webVapidKey = '';

  /// Тема FCM, на которую подписываются все устройства (рассылка «Страна дня»).
  static const countryOfTheDayTopic = 'country_of_the_day';
}
