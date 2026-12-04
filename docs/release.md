# Публикация GeoQuest (неделя 14)

## 1. Release-сборка

Один раз и потом перед каждым релизом: **`RELEASE.bat`**.

Скрипт `tool/release.ps1`:

1. При первом запуске создаёт ключ подписи `android/app/upload-keystore.jks` (alias `upload`, RSA 2048, срок 10000 дней)
   и файл `android/key.properties`. Оба файла в `.gitignore`. **Сделайте резервную копию ключа и пароля**:
   без них обновление в Google Play выпустить нельзя.
2. Генерирует иконку (`flutter_launcher_icons`) и splash-экран (`flutter_native_splash`) из `assets/branding/`.
3. Собирает:
   ```bash
   flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
   flutter build apk       --release --obfuscate --split-debug-info=build/symbols
   ```
4. Копирует результат в `release/geoquest.aab` и `release/geoquest.apk` и проверяет подпись (`apksigner verify`).

Где что настроено:

| Что | Где |
|---|---|
| Подпись | `android/app/build.gradle.kts` → `signingConfigs.release` (файл `key.properties` или переменные окружения в CI) |
| Версия | `pubspec.yaml` → `version: 1.0.0+10` (имя версии + versionCode) |
| Название | `AndroidManifest.xml` → `android:label="GeoQuest"` |
| Иконка, splash | `pubspec.yaml` → `flutter_launcher_icons`, `flutter_native_splash`; исходники — `assets/branding/` |
| Обфускация | флаги `--obfuscate --split-debug-info` (имена Dart-классов и методов в сборке заменены) |

## 2. Crashlytics

Подключение:

- пакет `firebase_crashlytics`, Gradle-плагины `com.google.gms.google-services` и `com.google.firebase.crashlytics`;
- `android/app/google-services.json` — конфигурация Android-приложения проекта `geoquest-knzhgn`;
- `lib/core/crash/crash_reporter.dart`: `FlutterError.onError` и `PlatformDispatcher.instance.onError` отправляют
  необработанные ошибки в Crashlytics.

Проверка:

1. Firebase Console → **Crashlytics** → выбрать Android-приложение → «Enable Crashlytics» (один раз).
2. Установить сборку на телефон → **Настройки → Диагностика → «Отправить тестовую ошибку»**: нефатальная ошибка уходит сразу.
3. «Тестовый сбой приложения» закрывает приложение, а отчёт уходит при следующем запуске.
4. Через 2–5 минут отчёт появится в консоли. Скриншот для отчёта: *Crashlytics → Issues*.

Сборка обфусцирована, поэтому для читаемых стек-трейсов загрузите символы:

```bash
firebase crashlytics:symbols:upload --app=1:177259905783:android:9d858758b7923bd33549f2 build/symbols
```

## 3. Google Play Console

Если есть аккаунт разработчика (25 $):

1. *Create app* → название **GeoQuest**, язык по умолчанию — русский, приложение бесплатное.
2. *Testing → Internal testing → Create new release* → загрузить `release/geoquest.aab`.
   Google Play App Signing включается автоматически: наш ключ становится **upload key**.
3. *Testers* → добавить email-адреса → скопировать ссылку для тестировщиков.
4. Заполнить разделы *Main store listing* (тексты из [`store/listing.md`](store/listing.md)), *App content*
   (политика конфиденциальности, Data safety, возрастной рейтинг, реклама: нет).

Если аккаунта нет, сдаётся **подготовленный пакет**:

| Материал | Где |
|---|---|
| Подписанный AAB и APK | `release/` (после `RELEASE.bat`) |
| Описание (RU/EN), категория, теги | [`store/listing.md`](store/listing.md) |
| Политика конфиденциальности | [`store/privacy-policy.md`](store/privacy-policy.md) |
| Иконка 512×512 | `assets/branding/icon.png` (1024×1024, уменьшить до 512) |
| Скриншоты | `docs/store/screenshots/`: 4–8 штук с телефона, 1080×1920 или больше |

### Раздача через Firebase App Distribution

1. Firebase Console → **App Distribution** → *Get started*.
2. Перетащить `release/geoquest.apk` → добавить тестировщиков (email) → *Distribute*.
3. Тестировщики получают письмо со ссылкой на установку.

Или из командной строки:

```bash
firebase appdistribution:distribute release/geoquest.apk \
  --app 1:177259905783:android:9d858758b7923bd33549f2 \
  --testers "teacher@almau.edu.kz" --release-notes "GeoQuest 1.0.0"
```

## 4. App Store: шаги публикации (без загрузки)

1. Apple Developer Program (99 $/год), Mac с Xcode.
2. `flutterfire configure --platforms=ios` (iOS-приложение в Firebase, `GoogleService-Info.plist`).
3. `ios/Runner/Info.plist`: `NSLocationWhenInUseUsageDescription` (геопозиция), `NSMotionUsageDescription`
   (акселерометр); ключ Google Maps — в `AppDelegate.swift` (`GMSServices.provideAPIKey`).
4. Platform Channel: обработчик `kz.almau.geoquest/device` на Swift в `AppDelegate.swift`
   (`UIDevice.current.batteryLevel`, `UIDevice.current.model`).
5. Xcode → *Signing & Capabilities*: Team, Bundle ID `kz.almau.geoquest`, Push Notifications, Background Modes → Remote notifications.
   APNs-ключ загрузить в Firebase → Cloud Messaging.
6. `flutter build ipa --obfuscate --split-debug-info=build/ios-symbols`.
7. Transporter / Xcode Organizer → загрузка в App Store Connect → TestFlight → заполнить карточку
   (скриншоты 6.7" и 5.5", описание, политика конфиденциальности, App Privacy) → *Submit for Review*.

## 5. CI: подписанная сборка в GitHub Actions

Workflow `.github/workflows/ci.yml` подписывает release, если заданы секреты
(*Settings → Secrets and variables → Actions*):

| Секрет | Значение |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | `upload-keystore.jks` в base64: PowerShell `[Convert]::ToBase64String([IO.File]::ReadAllBytes('android\app\upload-keystore.jks'))` |
| `ANDROID_KEYSTORE_PASSWORD` | пароль хранилища |
| `ANDROID_KEY_ALIAS` | `upload` |
| `ANDROID_KEY_PASSWORD` | пароль ключа |
| `MAPS_API_KEY` | ключ Google Maps |

Без секретов APK подписывается debug-ключом: пайплайн всё равно зелёный, артефакт доступен.
