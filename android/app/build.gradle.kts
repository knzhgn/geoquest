import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // Неделя 14: Firebase-конфиг из google-services.json и Crashlytics
    // (плагин добавляет build ID, без которого Crashlytics не запускается).
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
}

fun loadProperties(name: String): Properties = Properties().apply {
    val file = rootProject.file(name)
    if (file.exists()) FileInputStream(file).use { load(it) }
}

// android/key.properties — данные для подписи (в git НЕ попадает, см. .gitignore).
val keystoreProperties = loadProperties("key.properties")
// android/local.properties — локальные настройки, сюда же кладём MAPS_API_KEY.
val localProperties = loadProperties("local.properties")

/** Сначала переменная окружения (CI, GitHub Secrets), затем файл. */
fun setting(env: String, props: Properties, key: String): String? =
    System.getenv(env)?.takeIf { it.isNotBlank() } ?: props.getProperty(key)

android {
    namespace = "kz.almau.geoquest"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "kz.almau.geoquest"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Неделя 9: ключ Google Maps → AndroidManifest (${MAPS_API_KEY}).
        manifestPlaceholders["MAPS_API_KEY"] =
            setting("MAPS_API_KEY", localProperties, "MAPS_API_KEY") ?: ""
    }

    // Неделя 14: подпись release-сборки собственным ключом (upload key).
    signingConfigs {
        create("release") {
            val store = setting("ANDROID_KEYSTORE_PATH", keystoreProperties, "storeFile")
            if (store != null) {
                storeFile = file(store)
                storePassword = setting("ANDROID_KEYSTORE_PASSWORD", keystoreProperties, "storePassword")
                keyAlias = setting("ANDROID_KEY_ALIAS", keystoreProperties, "keyAlias")
                keyPassword = setting("ANDROID_KEY_PASSWORD", keystoreProperties, "keyPassword")
            }
        }
    }

    buildTypes {
        release {
            val release = signingConfigs.getByName("release")
            // Нет ключа (например, сборка в CI без секретов) — подписываем
            // debug-ключом, чтобы APK всё равно собрался.
            signingConfig = if (release.storeFile != null) release else signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
