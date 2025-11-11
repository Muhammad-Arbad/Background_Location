package com.example.map_project

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "background_service_channel"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startService" -> {
                        val intent = Intent(this, MyBackgroundService::class.java)
                        startForegroundService(intent)
                        result.success("Service Started")
                    }
                    "stopService" -> {
                        val intent = Intent(this, MyBackgroundService::class.java)
                        stopService(intent)
                        result.success("Service Stopped")
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
