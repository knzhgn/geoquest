import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/countries_page.dart';
import '../../domain/entities/quiz.dart';
import '../../presentation/settings/settings_provider.dart';

/// Строки интерфейса на двух языках (русский и английский).
///
/// Язык хранится в настройках (SharedPreferences) и переключается
/// без перезапуска: экраны берут строки через `context.s`.
class Strings {
  const Strings(this.languageCode);

  final String languageCode;

  bool get _ru => languageCode == 'ru';
  String _t(String ru, String en) => _ru ? ru : en;

  // Общие
  String get appName => 'GeoQuest';
  String get retry => _t('Повторить', 'Retry');
  String get loading => _t('Загрузка…', 'Loading…');
  String get offlineBanner =>
      _t('Нет сети — показаны сохранённые данные', 'Offline — showing saved data');
  String get nothingFound => _t('Ничего не найдено', 'Nothing found');
  String get somethingWrong => _t('Что-то пошло не так', 'Something went wrong');

  // Навигация
  String get navHome => _t('Главная', 'Home');
  String get navCountries => _t('Страны', 'Countries');
  String get navQuiz => _t('Викторина', 'Quiz');
  String get navFavorites => _t('Избранное', 'Favorites');
  String get navSettings => _t('Настройки', 'Settings');

  // Вход
  String get loginTitle => _t('Добро пожаловать в GeoQuest', 'Welcome to GeoQuest');
  String get loginSubtitle =>
      _t('Изучайте страны мира и проверяйте себя в викторинах',
          'Explore the countries of the world and test yourself');
  String get name => _t('Имя', 'Name');
  String get email => 'Email';
  String get password => _t('Пароль', 'Password');
  String get signIn => _t('Войти', 'Sign in');
  String get signOut => _t('Выйти', 'Sign out');
  String get emailRequired => _t('Введите email', 'Enter email');
  String get emailInvalid => _t('Некорректный email', 'Invalid email');
  String get passwordShort =>
      _t('Минимум 6 символов', 'At least 6 characters');
  String get signUp => _t('Регистрация', 'Sign up');
  String get createAccount => _t('Создать аккаунт', 'Create account');
  String get nameRequired => _t('Введите имя', 'Enter your name');
  String get forgotPassword => _t('Забыли пароль?', 'Forgot password?');
  String get or => _t('или', 'or');
  String get continueWithGoogle => _t('Войти через Google', 'Continue with Google');

  // Главная
  String hello(String name) => _t('Привет, $name!', 'Hi, $name!');
  String get countryOfTheDay => _t('Страна дня', 'Country of the day');
  String get quickQuiz => _t('Быстрая викторина', 'Quick quiz');
  String get quickQuizHint =>
      _t('10 флагов — угадаете все?', '10 flags — can you get them all?');
  String get exploreRegions => _t('Регионы мира', 'World regions');
  String get statCountries => _t('стран', 'countries');
  String get statFavorites => _t('в избранном', 'favorites');
  String get statBest => _t('лучший результат', 'best score');
  String get shakeHint => _t('Встряхните телефон — откроется случайная страна',
      'Shake your phone to open a random country');

  // Каталог
  String get searchHint =>
      _t('Страна, столица или код (KAZ)', 'Country, capital or code (KAZ)');
  String get allRegions => _t('Весь мир', 'Whole world');
  String foundCount(int n) => _t('Найдено: $n', 'Found: $n');

  String region(WorldRegion region) => switch (region) {
        WorldRegion.africa => _t('Африка', 'Africa'),
        WorldRegion.americas => _t('Америка', 'Americas'),
        WorldRegion.asia => _t('Азия', 'Asia'),
        WorldRegion.europe => _t('Европа', 'Europe'),
        WorldRegion.oceania => _t('Океания', 'Oceania'),
      };

  String regionName(String apiName) {
    final r = WorldRegion.fromApi(apiName);
    if (r != null) return region(r);
    return apiName == 'Antarctic' ? _t('Антарктика', 'Antarctic') : apiName;
  }

  // Карточка страны
  String get capital => _t('Столица', 'Capital');
  String get regionLabel => _t('Регион', 'Region');
  String get population => _t('Население', 'Population');
  String get area => _t('Площадь', 'Area');
  String get density => _t('Плотность', 'Density');
  String get languages => _t('Языки', 'Languages');
  String get currencies => _t('Валюты', 'Currencies');
  String get timezones => _t('Часовые пояса', 'Time zones');
  String get neighbours => _t('Соседи', 'Neighbours');
  String get noNeighbours => _t('Нет сухопутных границ', 'No land borders');
  String get coordinates => _t('Координаты', 'Coordinates');
  String get addToFavorites => _t('В избранное', 'Add to favorites');
  String get removeFromFavorites => _t('Убрать из избранного', 'Remove from favorites');
  String get noCapital => _t('нет', 'none');
  String get kmSquared => _t('км²', 'km²');
  String get perKm => _t('чел./км²', 'people/km²');

  String get showOnMap => _t('На карте', 'Show on map');

  // Карта (неделя 9)
  String get worldMap => _t('Карта мира', 'World map');
  String get worldMapHint =>
      _t('Все страны на карте и ближайшие к вам', 'All countries on a map and the ones near you');
  String get whereAmI => _t('Где я?', 'Where am I?');
  String get locationDenied => _t('Нет доступа к геопозиции — разрешите его, чтобы найти страны рядом',
      'No location access — allow it to find countries near you');
  String get locationDeniedForever => _t('Доступ к геопозиции запрещён. Включите его в настройках приложения',
      'Location access is blocked. Enable it in app settings');
  String get locationServiceOff =>
      _t('Геолокация на устройстве выключена', 'Location services are turned off');
  String get locationUnavailable =>
      _t('Не удалось определить местоположение', 'Could not get your location');
  String get openSettings => _t('Настройки', 'Settings');
  String distanceFromYou(String km) => _t('$km км от вас', '$km km from you');

  // Избранное
  String get favoritesEmpty =>
      _t('Пока пусто. Нажмите ♡ в карточке страны.', 'Empty. Tap ♡ on a country page.');

  // Викторина
  String get quizTitle => _t('Викторина', 'Quiz');
  String get quizType => _t('Тип вопросов', 'Question type');
  String get quizRegion => _t('Регион', 'Region');
  String get quizStart => _t('Начать', 'Start');
  String get quizHistory => _t('История', 'History');
  String get quizHistoryEmpty =>
      _t('Вы ещё не проходили викторины', 'No quizzes yet');
  String quizTypeName(QuizType type) => switch (type) {
        QuizType.flagToCountry => _t('Флаг → страна', 'Flag → country'),
        QuizType.countryToCapital => _t('Страна → столица', 'Country → capital'),
        QuizType.capitalToCountry => _t('Столица → страна', 'Capital → country'),
      };
  String quizPrompt(QuizType type) => switch (type) {
        QuizType.flagToCountry => _t('Чей это флаг?', 'Whose flag is this?'),
        QuizType.countryToCapital => _t('Какая столица у страны', 'What is the capital of'),
        QuizType.capitalToCountry => _t('Столицей какой страны является', 'Which country has the capital'),
      };
  String questionOf(int n, int total) => _t('Вопрос $n из $total', 'Question $n of $total');
  String get next => _t('Далее', 'Next');
  String get finish => _t('Завершить', 'Finish');
  String get correct => _t('Верно!', 'Correct!');
  String wrong(String answer) => _t('Неверно. Правильно: $answer', 'Wrong. Answer: $answer');
  String get quizFinished => _t('Викторина завершена', 'Quiz finished');
  String score(int correct, int total) =>
      _t('$correct из $total правильно', '$correct of $total correct');
  String get playAgain => _t('Ещё раз', 'Play again');
  String get backToQuizzes => _t('К викторинам', 'Back to quizzes');
  String get notEnoughCountries =>
      _t('Недостаточно стран для викторины', 'Not enough countries for a quiz');
  String get exitQuizTitle => _t('Выйти из викторины?', 'Leave the quiz?');
  String get exitQuizBody =>
      _t('Результат не сохранится.', 'Your progress will be lost.');
  String get stay => _t('Остаться', 'Stay');
  String get leave => _t('Выйти', 'Leave');

  // Настройки
  String get theme => _t('Тема', 'Theme');
  String get themeSystem => _t('Системная', 'System');
  String get themeLight => _t('Светлая', 'Light');
  String get themeDark => _t('Тёмная', 'Dark');
  String get language => _t('Язык', 'Language');
  String get quizLength => _t('Вопросов в викторине', 'Questions per quiz');
  String get account => _t('Аккаунт', 'Account');
  String get cloudSync => _t('Синхронизация', 'Sync');
  String get cloudOn => _t('Firebase: избранное и результаты сохраняются в облаке',
      'Firebase: favorites and results are saved to the cloud');
  String get cloudOff => _t('Локальный режим: Firebase не настроен',
      'Local mode: Firebase is not configured');
  String get pushToken => _t('FCM-токен устройства (для тестового push)',
      'Device FCM token (for a test push)');
  String get copied => _t('Скопировано', 'Copied');
  String get open => _t('Открыть', 'Open');
  String get stateDemo => _t('Демо: setState → InheritedWidget → Provider',
      'Demo: setState → InheritedWidget → Provider');
  // Устройство (неделя 11, Platform Channel)
  String get device => _t('Устройство', 'Device');
  String get deviceUnavailable => _t('Доступно только на Android', 'Available on Android only');
  String get battery => _t('Заряд батареи', 'Battery');
  String get charging => _t('заряжается', 'charging');
  String get testVibration => _t('Проверить вибрацию', 'Test vibration');
  String androidVersion(String v, int sdk) => 'Android $v (API $sdk)';

  // Crashlytics (неделя 14)
  String get diagnostics => _t('Диагностика', 'Diagnostics');
  String get crashlyticsTest => _t('Отправить тестовую ошибку в Crashlytics',
      'Send a test error to Crashlytics');
  String get crashlyticsSent => _t('Отчёт отправлен — он появится в консоли Firebase в течение нескольких минут',
      'Report sent — it will appear in the Firebase console within a few minutes');
  String get crashlyticsCrash => _t('Тестовый сбой приложения', 'Test crash');
  String get crashlyticsCrashHint => _t('Приложение закроется; отчёт уйдёт при следующем запуске',
      'The app will close; the report is sent on next launch');
  String get crashlyticsOff => _t('Crashlytics работает только в Android-сборке с Firebase',
      'Crashlytics works only in the Android build with Firebase');

  String get optimizeImages => _t('Оптимизация изображений', 'Image optimization');
  String get optimizeImagesHint => _t('Флаги загружаются и декодируются в размере экрана (для замеров в DevTools)',
      'Flags are fetched and decoded at on-screen size (for DevTools profiling)');

  String get about => _t('О приложении', 'About');
  String get aboutText => _t(
        'Данные: mledoze/countries (через jsDelivr), население — Всемирный банк, флаги — flagcdn.com.',
        'Data: mledoze/countries (via jsDelivr), population — World Bank, flags — flagcdn.com.',
      );
}

extension StringsContext on BuildContext {
  /// Строки текущего языка; экран перестраивается при смене языка.
  Strings get s => watch<SettingsProvider>().strings;

  /// Строки без подписки — для колбэков (onPressed и т.п.).
  Strings get sRead => read<SettingsProvider>().strings;
}
