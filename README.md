# GeoQuest — справочник стран и викторины

[![CI](https://github.com/knzhgn/geoquest/actions/workflows/ci.yml/badge.svg)](https://github.com/knzhgn/geoquest/actions/workflows/ci.yml)

Индивидуальный проект по курсу мобильной разработки на Flutter.
Тема №21: **Country Explorer & Quiz**. Автор: Кенжегулов Нургазы.

## Постановка задачи

**Цель.** Помочь изучать географию в игровой форме: быстро найти страну, узнать о ней главное
(столица, население, языки, валюта, соседи) и закрепить знания в коротких викторинах по флагам и столицам.

**Целевая аудитория.**
- Школьники и студенты, которые готовятся к урокам географии и олимпиадам.
- Путешественники, которым нужна краткая справка о стране.
- Любители викторин, которые хотят соревноваться с собой (а с недели 8 — с другими).

**Аналоги.**

| Приложение | Что хорошо | Чего не хватает |
|---|---|---|
| Seterra Geography | Много типов викторин, карты | Нет справочника по странам, реклама |
| Flags of the World Quiz | Простые и быстрые викторины по флагам | Только флаги, нет фактов о странах |
| World Atlas & Map (Wikipedia-подобные атласы) | Подробные статьи | Нет игровой части, перегруженный интерфейс |

GeoQuest объединяет справочник и викторину: из карточки страны можно сразу проверить себя,
а вопросы викторины строятся из тех же живых данных.

## MVP

- Вход и регистрация (неделя 8 — Firebase Auth: email и Google).
- Главная: «страна дня», быстрая викторина, статистика, переход по регионам.
- Каталог 250 стран: поиск с debounce, фильтр по регионам, бесконечная прокрутка, pull-to-refresh.
- Карточка страны: флаг, столица, население, площадь, плотность, языки, валюты, часовые пояса, координаты, соседи.
- Викторина трёх типов (флаг → страна, страна → столица, столица → страна), выбор региона, история результатов.
- Избранное (работает без интернета, свайп для удаления с отменой).
- Настройки: тема (системная/светлая/тёмная), язык (RU/EN), длина викторины; сохраняются между запусками.
- Демо-экран управления состоянием (неделя 3).
- Карта мира на Google Maps: маркер каждой страны, «Где я?» — геопозиция и ближайшие страны (неделя 9).
- «Встряхните телефон — случайная страна»: акселерометр + вибрация через собственный MethodChannel (неделя 11).
- Сведения об устройстве и батарее из Kotlin-кода (Platform Channel), проверка Crashlytics в настройках (недели 11, 14).

## Экраны

| № | Экран | Маршрут | Что делает |
|---|---|---|---|
| 1 | Вход / регистрация | `/login` | Email + пароль, Google, сброс пароля; после входа — redirect на исходный маршрут |
| 2 | Главная | `/home` | Страна дня, быстрая викторина, статистика, регионы |
| 3 | Страны | `/countries?region=Europe` | Поиск, фильтр, пагинация, список / сетка |
| 4 | Карточка страны | `/countries/:code`, `/favorites/:code` | Факты, соседи, «в избранное» |
| 5 | Викторина: выбор | `/quiz` | Тип вопросов, регион, история |
| 6 | Викторина: игра | `/quiz/play?type=…&region=…&count=…` | Вопросы, подсветка ответа, итог |
| 7 | Избранное | `/favorites` | Список, свайп-удаление с отменой |
| 8 | Настройки | `/settings` | Тема, язык, длина викторины, выход |
| 9 | Демо состояния | `/settings/state-demo` | setState → InheritedWidget → Provider |
| 10 | Карта мира | `/map`, `/map?focus=KAZ` | Маркеры стран, «Где я?», ближайшие страны, обработка отказа в разрешении |

Эскизы: [`docs/sketches.png`](docs/sketches.png).

## Архитектура

Три слоя, зависимости направлены внутрь — к домену:

```
lib/
├── core/            DI, роутер, тема, строки (RU/EN), ошибки, общие виджеты
├── domain/          сущности (Country, QuizQuestion, …), интерфейсы репозиториев,
│                    бизнес-логика QuizGenerator — чистый Dart, без Flutter
├── data/            REST-клиент (dio), Hive, SharedPreferences, DTO + JSON,
│                    реализации репозиториев
└── presentation/    экраны, BLoC/Cubit, Provider
```

- **Domain** не знает про сеть, базу данных и Flutter → бизнес-логика тестируется обычными unit-тестами.
- **Data** реализует интерфейсы домена (`CountryRepositoryImpl implements CountryRepository`).
- **Presentation** зависит только от интерфейсов репозиториев.
- **Repository** — единая точка доступа к данным: экрану всё равно, пришли данные из сети, из Hive или из памяти.
- **Dependency Injection** — `get_it` (`lib/core/di/injector.dart`). Классы получают зависимости
  через конструктор и не обращаются к контейнеру сами, поэтому в тестах вместо них подставляются моки.

## Управление состоянием

### Неделя 3: setState → InheritedWidget → Provider

Одна функция («избранное» на статичных данных) реализована тремя способами — экран
*Настройки → Демо* (`lib/presentation/state_demo/`).

| Подход | Плюсы | Минусы | Когда применять |
|---|---|---|---|
| `setState` | Ноль зависимостей, проще некуда | Состояние заперто в одном виджете; данные и колбэки приходится прокидывать параметрами; перестраивается весь виджет | Локальное UI-состояние: открыт ли пароль, выбранная вкладка, анимация |
| `InheritedWidget` | Данные доступны любому потомку через `of(context)`; перестраиваются только зависимые виджеты | Много шаблонного кода (StatefulWidget + InheritedWidget + `updateShouldNotify`); легко ошибиться с уведомлениями | Когда нужно понять механизм или нельзя тянуть пакеты |
| `Provider` | Тот же InheritedWidget, но без шаблонного кода; логика в отдельном `ChangeNotifier`, который легко тестировать; `select` для точечных перестроений | Для сложных сценариев (цепочки асинхронных событий, отмена запросов) `ChangeNotifier` разрастается | Простое общее состояние: настройки, корзина, текущий пользователь |

### Неделя 4: почему Provider + BLoC

- **Provider** — для простых сценариев: `SettingsProvider` (тема, язык, длина викторины). Событий нет,
  достаточно `notifyListeners()`.
- **BLoC / Cubit** (`flutter_bloc`) — для основной логики:
  - `CountriesBloc` — полноценный BLoC с событиями: поиск с `debounce` + `switchMap`
    (через `stream_transform`), фильтр, пагинация, refresh. Трансформеры событий — то,
    чего нет в Provider и что тяжело сделать вручную.
  - `QuizCubit`, `CountryDetailCubit`, `HomeCubit`, `FavoritesCubit`, `AuthCubit` — Cubit'ы: логика
    линейная, отдельные классы событий не нужны.
- Состояния неизменяемые (`Equatable`), переходы предсказуемы и покрываются `bloc_test`.

## Данные: REST API и JSON (неделя 5)

- Источники (открытые, без API-ключей, с CORS — работают и на Android, и в браузере):
  - справочник стран — датасет [mledoze/countries](https://github.com/mledoze/countries) через CDN jsDelivr
    (тот же формат, на котором был построен REST Countries v3);
  - население — [REST API Всемирного банка](https://datahelpdesk.worldbank.org/knowledgebase/articles/889392),
    индикатор `SP.POP.TOTL`;
  - флаги — flagcdn.com по коду страны.

  Изначально использовался REST Countries v3.1, но в октябре 2026 его отключили
  (новая v5 требует регистрацию и ключ), поэтому источник заменён — благодаря паттерну
  Repository изменился только один класс `CountriesApi`.
- Клиент — `dio` с таймаутами (подключение 15 с, ответ 30 с); два запроса идут параллельно и
  объединяются по коду alpha-3. Все `DioException` переводятся в доменные ошибки
  `NetworkFailure / ServerFailure / NotFoundFailure`.
- Модели — `json_serializable` (`lib/data/models/country_model.dart` + сгенерированный `.g.dart`).
  Перегенерация: `dart run build_runner build`.
- Состояния экранов: **loading / success / error / empty** (`lib/core/widgets/state_views.dart`).
- Поиск с debounce 400 мс, pull-to-refresh, бесконечная прокрутка по 20 элементов.

## Локальное хранение и offline-first (неделя 6)

| Что | Где | Зачем |
|---|---|---|
| Тема, язык, длина викторины | SharedPreferences | Настройки переживают перезапуск |
| Сессия пользователя (до недели 8) | SharedPreferences | Не просить вход при каждом запуске |
| Ответ API со списком стран + время сохранения | Hive, бокс `countries_cache` | Кэш, работа без сети |
| Открытые карточки стран | Hive, `countries_cache` | Карточка открывается без сети |
| Избранное | Hive, `favorites` | Пользовательские данные |
| История викторин | Hive, `quiz_history` | Статистика и лучший результат |

Стратегия `CountryRepositoryImpl`:
1. список уже в памяти → сразу;
2. кэш в Hive моложе 12 часов → без запроса в сеть;
3. иначе запрос в сеть, ответ сохраняется в Hive;
4. сети нет → старый кэш и плашка «Нет сети — показаны сохранённые данные»;
5. нет ни сети, ни кэша → состояние error с кнопкой «Повторить».

Флаги кэшируются `cached_network_image`. Викторины тоже работают офлайн — вопросы строятся из кэша.

## Навигация и адаптивность (неделя 7)

- **GoRouter**: именованные маршруты, параметр пути `:code`, query-параметры (`region`, `type`, `count`).
- **Вложенная навигация**: `StatefulShellRoute.indexedStack` — у каждой вкладки свой стек
  (карточка страны открывается внутри вкладки, состояние вкладок сохраняется).
- Игра викторины открывается на корневом навигаторе — поверх нижней панели; выход во время игры
  требует подтверждения (`PopScope`).
- **Защита маршрутов**: `redirect` пускает без входа только на `/login`, а после входа возвращает
  на исходный адрес (`/login?from=/countries/KAZ`). GoRouter слушает `AuthCubit` через `refreshListenable`.
- **Адаптивная вёрстка** (`Breakpoints` в `app_theme.dart`):
  - < 600 px — `NavigationBar` снизу, список стран;
  - ≥ 600 px — `NavigationRail` слева, сетка карточек, карточка страны в две колонки, главная в две колонки;
  - ≥ 1000 px — развёрнутая боковая панель с подписями;
  - альбомная ориентация в игре: вопрос слева, варианты справа (`OrientationBuilder`).

## Firebase (неделя 8)

| Что | Как сделано | Файлы |
|---|---|---|
| **Authentication** | Регистрация и вход по email/паролю, вход через Google (Android — `google_sign_in` 7 + Credential Manager, web — popup), сброс пароля. Ошибки Firebase переводятся в понятные сообщения | `data/repositories/firebase_auth_repository.dart`, `presentation/auth/` |
| **Защита маршрутов** | `AuthCubit` подписан на `FirebaseAuth.userChanges()`; GoRouter делает redirect на `/login` и обратно | `core/router/app_router.dart` |
| **Cloud Firestore** | `users/{uid}` — профиль и FCM-токены; `favorites/{code}` — избранное; `quiz_results/{id}` — результаты викторин. Hive остаётся основным хранилищем (офлайн), Firestore — облачная копия: при входе данные объединяются в обе стороны, дальше каждое изменение сразу уходит в облако (без сети Firestore ставит запись в очередь) | `data/datasources/remote/user_firestore_data_source.dart`, `data/services/user_sync_service.dart` |
| **Security Rules** | Пользователь читает и пишет только свои документы; проверка полей; результаты викторин нельзя изменить задним числом; всё остальное закрыто | [`firestore.rules`](firestore.rules) |
| **Cloud Messaging** | Запрос разрешения, FCM-токен сохраняется в Firestore и показывается в настройках, подписка на тему `country_of_the_day`, push в фоне — системное уведомление, при открытом приложении — SnackBar; если в data есть `country: KAZ`, нажатие открывает карточку страны | `data/services/push_notification_service.dart`, `main.dart`, `app.dart` |

**Локальный режим.** Если `lib/firebase_options.dart` — заглушка (или платформа не поддерживается),
приложение работает как раньше: локальный вход, данные только на устройстве. Поэтому тесты
не зависят от Firebase.

**Проверка push.** Firebase Console → Messaging → *New campaign* → *Notifications* →
*Send test message* → вставить токен из *Настройки → FCM-токен*. Дополнительно в *Custom data*
можно указать `country = JPN` — по нажатию откроется Япония.

**Настройка с нуля** (уже сделано для этого репозитория):
```bash
npm install -g firebase-tools && firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=<id> --platforms=android,web   # создаёт lib/firebase_options.dart
firebase deploy --only firestore:rules
```
В консоли: Authentication → Sign-in method → включить *Email/Password* и *Google*;
для Google на Android добавить SHA-1 (`cd android && gradlew signingReport`) и указать
Web client ID в `lib/core/config/firebase_config.dart`.

## Карты и геолокация (неделя 9)

| Что | Как сделано | Файлы |
|---|---|---|
| **Google Maps** | Маркер на каждую страну (координаты центра), информационное окно с названием и столицей, тап по маркеру — карточка внизу, тап по карточке — страница страны. Тёмный стиль карты в тёмной теме | `presentation/map/map_screen.dart`, `map_styles.dart` |
| **Камера карты** | `animateCamera` к выбранной стране; переход «На карте» из карточки страны открывает `/map?focus=KAZ` | `map_screen.dart`, `country_detail_screen.dart` |
| **Геопозиция** | `geolocator`: проверка службы → разрешение → позиция (точность low, таймаут 20 с, запасной вариант — последняя известная) | `data/repositories/geolocator_location_repository.dart` |
| **Ближайшие страны** | Формула гаверсинусов, чистый Dart — покрыто unit-тестами | `domain/services/geo_math.dart` |
| **Отказ в разрешении** | Отдельные состояния: «отказано» → «Повторить», «больше не спрашивать» → настройки приложения, GPS выключен → настройки геолокации, таймаут → «Повторить». Без разрешения карта работает, просто без «Где я?» | `domain/repositories/location_repository.dart`, `map_cubit.dart` |

**Ключ Google Maps** (Google Cloud Console → APIs & Services → включить *Maps SDK for Android* и *Maps JavaScript API*
→ Credentials → API key):

- Android: строка `MAPS_API_KEY=ваш_ключ` в `android/local.properties` (файл не коммитится);
  `build.gradle.kts` подставляет её в `AndroidManifest.xml`. В CI — секрет `MAPS_API_KEY`.
- Web: заменить `MAPS_API_KEY` в `web/index.html`.

## Производительность (неделя 10)

`ListView.builder` / `GridView.builder`, пагинация по 20, `cached_network_image`, флаги нужного размера
и декодирование под размер экрана (`memCacheWidth`), маркеры карты строятся один раз, `select` / `buildWhen`.
Подробно, а также инструкция по замерам в DevTools «до/после» (переключатель *Настройки → Диагностика →
Оптимизация изображений*) — в [`docs/performance.md`](docs/performance.md).

## Нативные возможности (неделя 11)

**Датчик — акселерометр** (`sensors_plus`). На главной: встряхните телефон, и откроется случайная страна.

```
акселерометр ──► ShakeDetector (domain, чистый Dart) ──► ShakeCubit ──► вибрация (MethodChannel)
  sensors_plus      ≥ 2 пиков > 2.5 g за 0.8 с,            случайная        └► переход в карточку
                    пауза 1.5 с между срабатываниями         страна
```

**Собственный Platform Channel** — `MethodChannel('kz.almau.geoquest/device')`:

| Метод | Kotlin (`MainActivity.kt`) | Где используется |
|---|---|---|
| `getDeviceInfo` | `Build.MANUFACTURER`, `Build.MODEL`, `Build.VERSION` | Настройки → Устройство |
| `getBatteryLevel` | `BatteryManager.BATTERY_PROPERTY_CAPACITY` | Настройки → Устройство |
| `isCharging` | broadcast `ACTION_BATTERY_CHANGED` | Настройки → Устройство |
| `vibrate(ms)` | `VibratorManager` (Android 12+) / `Vibrator` | Встряхивание, «Проверить вибрацию» |

Dart-сторона — `lib/data/datasources/native/device_channel.dart`: ошибки `PlatformException` и отсутствие
нативной части (`MissingPluginException` в web/Windows) обрабатываются, приложение не падает.
Тест `test/data/device_channel_test.dart` подменяет нативный обработчик и проверяет обмен сообщениями.

## CI/CD (неделя 12)

GitHub Actions — [`.github/workflows/ci.yml`](.github/workflows/ci.yml), при каждом пуше и pull request:

1. **check**: `flutter pub get` → `dart format --set-exit-if-changed` → `flutter analyze` →
   `flutter test --coverage` → порог покрытия 40 % (`tool/coverage.dart`, таблица покрытия в Summary запуска) → артефакт `coverage-lcov`;
2. **build**: `flutter build apk --release --obfuscate` (для `main` — ещё и AAB) → артефакт `geoquest-apk-N`;
3. **integration** (`main` и ручной запуск): эмулятор Android API 34 → `flutter test integration_test`.

Подпись release в CI — через секреты (см. [`docs/release.md`](docs/release.md#5-ci-подписанная-сборка-в-github-actions)),
без них APK подписывается debug-ключом.

## Тестирование (неделя 13)

| Уровень | Файлы | Что проверяется |
|---|---|---|
| Unit | `test/domain/*`, `test/data/*`, `test/presentation/*_cubit_test.dart`, `countries_bloc_test.dart` | QuizGenerator, GeoMath, ShakeDetector, разбор JSON, offline-first репозиторий, MethodChannel, все BLoC/Cubit (`bloc_test`, моки `mocktail`) |
| Widget | `test/widget_test.dart`, `test/presentation/screens_test.dart` | Вход, главная, каталог (поиск, фильтр, пусто, ошибка), карточка страны, избранное (свайп), выбор викторины, игра, настройки, карта (подсказки об отказе), демо состояния |
| Integration | `integration_test/app_test.dart` | Сквозной сценарий на устройстве: вход → каталог → карточка → избранное → викторина целиком |

```bash
flutter test --coverage                         # unit + widget
dart run tool/coverage.dart coverage/lcov.info 40
flutter test integration_test                   # нужен телефон или эмулятор
```

## Публикация (неделя 14)

- Подписанная release-сборка: `RELEASE.bat` (ключ, иконка, splash, AAB + APK с `--obfuscate`).
- Firebase Crashlytics: необработанные ошибки уходят в консоль; проверка — *Настройки → Диагностика*.
- Пакет для Google Play: описание, Data safety, политика конфиденциальности — [`docs/store/`](docs/store/);
  шаги Play Console, Firebase App Distribution и App Store — [`docs/release.md`](docs/release.md).

## Тесты

```
test/
├── data/country_model_test.dart        разбор JSON, значения по умолчанию, toJson ↔ fromJson
├── data/country_repository_test.dart   offline-first, кэш, пагинация, поиск (mocktail)
├── data/local_repositories_test.dart   вход, избранное, история, настройки, синхронизация с облаком
├── data/device_channel_test.dart       собственный MethodChannel (неделя 11)
├── domain/quiz_generator_test.dart     генерация вопросов
├── domain/geo_math_test.dart           расстояния и ближайшие страны (неделя 9)
├── domain/shake_detector_test.dart     распознавание встряхивания (неделя 11)
├── presentation/countries_bloc_test.dart  bloc_test: loading/success/failure, debounce, пагинация
├── presentation/quiz_cubit_test.dart   ход викторины и сохранение результата
├── presentation/map_cubit_test.dart    карта: загрузка, геопозиция, отказ в разрешении
├── presentation/shake_cubit_test.dart  встряхивание → вибрация → случайная страна
├── presentation/screens_test.dart      widget-тесты экранов
├── helpers/test_app.dart               общие моки и обёртка приложения
└── widget_test.dart                    экран входа, ErrorView, экран игры
integration_test/app_test.dart          сквозной сценарий на устройстве
```

## Запуск

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # пересоздать *.g.dart (необязательно)
dart format .
flutter analyze
flutter test --coverage
flutter run
```

На Windows то же самое делают `SETUP.bat` (один раз: создаёт папки платформ) и `CHECK.bat`
(pub get, format, analyze, test, покрытие). Release-сборка — `RELEASE.bat`.

Задачи на Dart (неделя 1): `dart run dart_tasks/tasks.dart`.

## Прогресс по неделям

| Неделя | Тема | Статус | Где смотреть |
|---|---|---|---|
| 1 | Flutter и Dart | ✅ | `dart_tasks/tasks.dart`, этот README |
| 2 | Виджеты и UI | ✅ | `docs/sketches.png`, `lib/presentation/*`, `core/theme` |
| 3 | setState / InheritedWidget / Provider | ✅ | `presentation/state_demo/`, `settings_provider.dart` |
| 4 | BLoC, слои, Repository, DI | ✅ | `domain/`, `data/`, `core/di/injector.dart` |
| 5 | REST API и JSON | ✅ | `data/datasources/remote/countries_api.dart`, `data/models/` |
| 6 | Локальное хранение | ✅ | `data/datasources/local/`, `country_repository_impl.dart` |
| 7 | Навигация и адаптивность | ✅ | `core/router/`, `presentation/shell/app_shell.dart` |
| 8 | Firebase | ✅ | `firebase_auth_repository.dart`, `user_firestore_data_source.dart`, `firestore.rules`, `push_notification_service.dart` |
| 9 | Карты и геолокация | ✅ | `presentation/map/`, `geo_math.dart`, `geolocator_location_repository.dart` |
| 10 | Производительность | ✅ | [`docs/performance.md`](docs/performance.md), `flag_image.dart` |
| 11 | Нативные функции | ✅ | `MainActivity.kt`, `device_channel.dart`, `shake_detector.dart`, `shake_cubit.dart` |
| 12 | CI/CD | ✅ | `.github/workflows/ci.yml`, `tool/coverage.dart` |
| 13 | Тесты | ✅ | `test/`, `integration_test/` |
| 14 | Публикация | ✅ | `RELEASE.bat`, `crash_reporter.dart`, [`docs/release.md`](docs/release.md), [`docs/store/`](docs/store/) |
| 15 | Презентация и РК2 | ✅ | Демонстрация на устройстве, тесты, профилирование |

## Источники данных

- [mledoze/countries](https://github.com/mledoze/countries) — данные о странах (ODbL).
- [World Bank API](https://data.worldbank.org) — население (CC BY 4.0).
- [Flagpedia / flagcdn.com](https://flagcdn.com) — изображения флагов.
