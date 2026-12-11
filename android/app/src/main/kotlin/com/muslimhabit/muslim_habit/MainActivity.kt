package com.muslimhabit.muslim_habit

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.muslimhabit/custom_notification"
    private val ALARM_CHANNEL = "com.muslimhabit/alarm_engine"
    private var pendingPayload: String? = null
    private var methodChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        val payload = intent?.getStringExtra("notification_payload")
        if (!payload.isNullOrEmpty()) {
            pendingPayload = payload
            methodChannel?.invokeMethod("onNotificationClicked", payload)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "showCustomNotification" -> {
                        val id = call.argument<Int>("id") ?: 1001
                        val title = call.argument<String>("title") ?: "Muslim Habbit"
                        val message = call.argument<String>("message") ?: ""
                        val timeStr = call.argument<String>("time")
                        val payload = call.argument<String>("payload")

                        CustomNotificationManager.showCustomNotification(
                            context = applicationContext,
                            id = id,
                            title = title,
                            message = message,
                            timeStr = timeStr,
                            payload = payload
                        )
                        result.success(true)
                    }
                    "scheduleCustomNotification" -> {
                        val id = call.argument<Int>("id") ?: 1001
                        val title = call.argument<String>("title") ?: "Muslim Habbit"
                        val message = call.argument<String>("message") ?: ""
                        val targetEpochMillis = (call.argument<Number>("targetEpochMillis"))?.toLong() ?: System.currentTimeMillis()
                        val payload = call.argument<String>("payload")

                        CustomNotificationManager.scheduleCustomNotification(
                            context = applicationContext,
                            id = id,
                            title = title,
                            message = message,
                            targetEpochMillis = targetEpochMillis,
                            payload = payload
                        )
                        result.success(true)
                    }
                    "cancelCustomNotification" -> {
                        val id = call.argument<Int>("id") ?: 1001
                        CustomNotificationManager.cancelCustomNotification(applicationContext, id)
                        result.success(true)
                    }
                    "getPendingPayload" -> {
                        val payload = pendingPayload
                        pendingPayload = null
                        result.success(payload)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ALARM_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleNativeAlarm" -> {
                    val id = call.argument<Int>("id") ?: 201
                    val alarmType = call.argument<String>("alarmType") ?: "adzan"
                    val prayerKey = call.argument<String>("prayerKey") ?: ""
                    val title = call.argument<String>("title") ?: "Muslim Habbit"
                    val body = call.argument<String>("body") ?: ""
                    val soundName = call.argument<String>("soundName") ?: "adzan"
                    val triggerAtMillis = (call.argument<Number>("triggerAtMillis"))?.toLong() ?: 0L
                    val dateKey = call.argument<String>("dateKey") ?: ""

                    NativeAlarmScheduler.scheduleAlarm(
                        context = applicationContext,
                        id = id,
                        alarmType = alarmType,
                        prayerKey = prayerKey,
                        title = title,
                        body = body,
                        soundName = soundName,
                        triggerAtMillis = triggerAtMillis,
                        dateKey = dateKey
                    )
                    result.success(true)
                }
                "cancelNativeAlarm" -> {
                    val id = call.argument<Int>("id") ?: 201
                    NativeAlarmScheduler.cancelAlarm(applicationContext, id)
                    result.success(true)
                }
                "stopNativeAudio" -> {
                    val stopIntent = Intent(applicationContext, AlarmAudioService::class.java).apply {
                        action = AlarmAudioService.ACTION_STOP
                    }
                    applicationContext.startService(stopIntent)
                    result.success(true)
                }
                "getLocalTimeZoneId" -> {
                    result.success(TimeZone.getDefault().id)
                }
                else -> result.notImplemented()
            }
        }
    }
}
