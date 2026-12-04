package kz.almau.geoquest

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Неделя 11: собственный Platform Channel.
 *
 * Dart вызывает методы через MethodChannel("kz.almau.geoquest/device")
 * (lib/data/datasources/native/device_channel.dart), а этот код отвечает
 * данными Android API, к которым у Flutter нет прямого доступа.
 */
class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "kz.almau.geoquest/device"
        private const val MAX_VIBRATION_MS = 1000L
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getDeviceInfo" -> result.success(deviceInfo())

                    "getBatteryLevel" -> {
                        val level = batteryLevel()
                        if (level in 0..100) {
                            result.success(level)
                        } else {
                            result.error("UNAVAILABLE", "Уровень заряда недоступен", null)
                        }
                    }

                    "isCharging" -> result.success(isCharging())

                    "vibrate" -> {
                        val ms = (call.argument<Int>("ms") ?: 80).toLong()
                        vibrate(ms.coerceIn(1L, MAX_VIBRATION_MS))
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    /** Модель и версия ОС — класс android.os.Build. */
    private fun deviceInfo(): Map<String, Any> = mapOf(
        "manufacturer" to Build.MANUFACTURER.replaceFirstChar { it.uppercase() },
        "model" to Build.MODEL,
        "osVersion" to Build.VERSION.RELEASE,
        "sdkInt" to Build.VERSION.SDK_INT,
    )

    /** Заряд батареи в процентах — системный сервис BatteryManager. */
    private fun batteryLevel(): Int {
        val manager = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
        return manager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
    }

    /** Заряжается ли телефон — «липкий» broadcast ACTION_BATTERY_CHANGED. */
    private fun isCharging(): Boolean {
        val intent: Intent? = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val status = intent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        return status == BatteryManager.BATTERY_STATUS_CHARGING ||
            status == BatteryManager.BATTERY_STATUS_FULL
    }

    /** Вибрация: VibratorManager на Android 12+, Vibrator — на старых версиях. */
    private fun vibrate(ms: Long) {
        val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
        if (vibrator == null || !vibrator.hasVibrator()) return

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createOneShot(ms, VibrationEffect.DEFAULT_AMPLITUDE))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(ms)
        }
    }
}
