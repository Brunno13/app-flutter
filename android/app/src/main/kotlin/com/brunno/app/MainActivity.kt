package com.brunno.app

import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

// FlutterFragmentActivity (not FlutterActivity): local_auth 3.x shows the
// Android BiometricPrompt, which requires a FragmentActivity host. The
// secure-storage flush channel below keeps working unchanged because the
// engine configuration contract is identical.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val context = applicationContext
        MethodChannel(
            messenger,
            "app_flutter/secure_storage",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        ).setMethodCallHandler { call, result ->
            if (call.method != "flush") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            // flutter_secure_storage 11.2.0 uses apply() in this default namespace.
            // An empty commit waits for pending writes without reading any secrets.
            val completed = runCatching {
                context.getSharedPreferences("FlutterSecureStorage", MODE_PRIVATE)
                    .edit().commit()
            }.getOrDefault(false)
            result.success(completed)
        }
        MethodChannel(
            messenger,
            "app_flutter/device_info",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getAppVersion" -> {
                    val versionName = runCatching {
                        val packageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            context.packageManager.getPackageInfo(
                                context.packageName,
                                PackageManager.PackageInfoFlags.of(0),
                            )
                        } else {
                            @Suppress("DEPRECATION")
                            context.packageManager.getPackageInfo(context.packageName, 0)
                        }
                        packageInfo.versionName
                    }.getOrNull()
                    result.success(versionName)
                }
                "getDeviceInfo" -> {
                    val deviceName = runCatching {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N_MR1) {
                            Settings.Global.getString(
                                context.contentResolver,
                                Settings.Global.DEVICE_NAME,
                            )
                        } else {
                            null
                        }
                    }.getOrNull()
                    result.success(
                        mapOf(
                            "platform" to "Android",
                            "osVersion" to (Build.VERSION.RELEASE ?: ""),
                            "deviceName" to deviceName,
                            "manufacturer" to Build.MANUFACTURER,
                            "model" to Build.MODEL,
                            "isSimulator" to isAndroidEmulator(),
                        ),
                    )
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun isAndroidEmulator(): Boolean {
        val fingerprint = Build.FINGERPRINT ?: ""
        val model = Build.MODEL ?: ""
        val manufacturer = Build.MANUFACTURER ?: ""
        val brand = Build.BRAND ?: ""
        val device = Build.DEVICE ?: ""
        val product = Build.PRODUCT ?: ""
        val hardware = Build.HARDWARE ?: ""
        return fingerprint.startsWith("generic") ||
            fingerprint.startsWith("unknown") ||
            model.contains("google_sdk") ||
            model.contains("Emulator") ||
            model.contains("Android SDK built for") ||
            manufacturer.contains("Genymotion") ||
            (brand.startsWith("generic") && device.startsWith("generic")) ||
            product == "google_sdk" ||
            product.contains("sdk_gphone") ||
            hardware.contains("goldfish") ||
            hardware.contains("ranchu")
    }
}
