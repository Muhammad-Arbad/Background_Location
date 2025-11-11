package com.example.map_project

import android.app.*
import android.content.Intent
import android.os.*
import android.speech.tts.TextToSpeech
import androidx.core.app.NotificationCompat
import android.content.pm.ServiceInfo
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.*

class MyBackgroundService : Service(), TextToSpeech.OnInitListener {
    private var tts: TextToSpeech? = null
    private val handler = Handler(Looper.getMainLooper())
    private val interval: Long = 30_000 // 1 minute

    // 🧩 Flutter engine + method channel
    private lateinit var flutterEngine: FlutterEngine
    private lateinit var channel: MethodChannel
    private val CHANNEL = "background_service_channel"

    override fun onCreate() {
        super.onCreate()
        tts = TextToSpeech(this, this)
        startForegroundNotification()

        // ⚙️ Initialize Flutter engine for communication
        flutterEngine = FlutterEngine(this)
        flutterEngine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint.createDefault()
        )
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)

        scheduleVoiceTask()
    }

    override fun onInit(status: Int) {
        if (status == TextToSpeech.SUCCESS) {
            tts?.language = Locale.US
        }
    }

    private fun scheduleVoiceTask() {
        handler.postDelayed(object : Runnable {
            override fun run() {
//                speak("Hello! I am running in background every five minutes.")

                // ⏰ After 20 seconds, call Dart
//                handler.postDelayed({
                    triggerFlutterVoice()
//                }, 20_000) // 20 seconds

                handler.postDelayed(this, interval)
            }
        }, interval)
    }

    private fun speak(message: String) {
        tts?.speak(message, TextToSpeech.QUEUE_FLUSH, null, null)
    }

    // 🔥 Trigger Dart side
    private fun triggerFlutterVoice() {
        try {
            channel.invokeMethod("triggerFlutterVoice", null)
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun startForegroundNotification() {
        val channelId = "background_service_channel"
        val channelName = "Background Voice Service"
        val notificationManager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                channelName,
                NotificationManager.IMPORTANCE_LOW
            )
            notificationManager.createNotificationChannel(channel)
        }

        val notification = NotificationCompat.Builder(this, channelId)
            .setContentTitle("Voice Service Running")
            .setContentText("The app will speak every 5 minutes and call Flutter.")
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(1, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION)
        } else {
            startForeground(1, notification)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        return START_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        tts?.stop()
        tts?.shutdown()
        flutterEngine.destroy()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}

//package com.example.map_project
//
//import android.app.NotificationChannel
//import android.app.NotificationManager
//import android.app.Service
//import android.content.Intent
//import android.os.*
//import android.speech.tts.TextToSpeech
//import androidx.core.app.NotificationCompat
//import android.content.pm.ServiceInfo   // ✅ <-- this fixes the 'Unresolved reference' error
//import java.util.*
//
//class MyBackgroundService : Service(), TextToSpeech.OnInitListener {
//    private var tts: TextToSpeech? = null
//    private val handler = Handler(Looper.getMainLooper())
//    private val interval: Long = 1 * 60 * 1000 // 5 minutes
//
//    override fun onCreate() {
//        super.onCreate()
//        tts = TextToSpeech(this, this)
//        startForegroundNotification()
//        scheduleVoiceTask()
//    }
//
//    override fun onInit(status: Int) {
//        if (status == TextToSpeech.SUCCESS) {
//            tts?.language = Locale.US
//        }
//    }
//
//    private fun scheduleVoiceTask() {
//        handler.postDelayed(object : Runnable {
//            override fun run() {
//                speak("Hello! I am running in background every five minutes.")
//                handler.postDelayed(this, interval)
//            }
//        }, interval)
//    }
//
//    private fun speak(message: String) {
//        tts?.speak(message, TextToSpeech.QUEUE_FLUSH, null, null)
//    }
//
//    private fun startForegroundNotification() {
//        val channelId = "background_service_channel"
//        val channelName = "Background Voice Service"
//        val notificationManager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
//
//        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
//            val channel = NotificationChannel(
//                channelId,
//                channelName,
//                NotificationManager.IMPORTANCE_LOW
//            )
//            notificationManager.createNotificationChannel(channel)
//        }
//
//        val notification = NotificationCompat.Builder(this, channelId)
//            .setContentTitle("Voice Service Running")
//            .setContentText("The app will speak every 5 minutes.")
//            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
//            .build()
//
//        // ✅ Works on Android 10–15 safely
//        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
//            startForeground(1, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION)
//        } else {
//            startForeground(1, notification)
//        }
//    }
//
//    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
//        return START_STICKY
//    }
//
//    override fun onDestroy() {
//        handler.removeCallbacksAndMessages(null)
//        tts?.stop()
//        tts?.shutdown()
//        super.onDestroy()
//    }
//
//    override fun onBind(intent: Intent?): IBinder? = null
//}
