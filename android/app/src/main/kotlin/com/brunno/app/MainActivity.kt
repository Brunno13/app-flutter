package com.brunno.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

class MainActivity : FlutterActivity() {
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
    }
}
