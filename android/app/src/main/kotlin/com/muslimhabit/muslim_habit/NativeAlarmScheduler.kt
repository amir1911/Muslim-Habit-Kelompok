package com.muslimhabit.muslim_habit

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

object NativeAlarmScheduler {
    private const val PREFS_NAME = "muslimhabit_native_alarms"
    private const val KEY_ALARMS_JSON = "scheduled_alarms_v1"

    fun scheduleAlarm(
        context: Context,
        id: Int,
        alarmType: String,
        prayerKey: String,
        title: String,
        body: String,
        soundName: String,
        triggerAtMillis: Long,
        dateKey: String
    ) {
        if (triggerAtMillis <= System.currentTimeMillis()) return

        saveAlarmToStorage(
            context = context,
            id = id,
            alarmType = alarmType,
            prayerKey = prayerKey,
            title = title,
            body = body,
            soundName = soundName,
            triggerAtMillis = triggerAtMillis,
            dateKey = dateKey
        )

        scheduleSystemAlarm(
            context = context,
            id = id,
            alarmType = alarmType,
            prayerKey = prayerKey,
            title = title,
            body = body,
            soundName = soundName,
            triggerAtMillis = triggerAtMillis,
            dateKey = dateKey
        )
    }

    fun cancelAlarm(context: Context, id: Int) {
        removeAlarmFromStorage(context, id)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, NativeAlarmReceiver::class.java)
        val pending = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        )
        if (pending != null) {
            alarmManager.cancel(pending)
            pending.cancel()
        }
    }

    fun rescheduleAllFromStorage(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_ALARMS_JSON, null) ?: return
        val now = System.currentTimeMillis()
        val kept = JSONArray()

        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val obj = arr.getJSONObject(i)
                val triggerAt = obj.getLong("triggerAtMillis")
                if (triggerAt > now) {
                    kept.put(obj)
                    scheduleSystemAlarm(
                        context = context,
                        id = obj.getInt("id"),
                        alarmType = obj.optString("alarmType", "adzan"),
                        prayerKey = obj.optString("prayerKey", ""),
                        title = obj.optString("title", "Muslim Habbit"),
                        body = obj.optString("body", ""),
                        soundName = obj.optString("soundName", "adzan"),
                        triggerAtMillis = triggerAt,
                        dateKey = obj.optString("dateKey", "")
                    )
                }
            }
            prefs.edit().putString(KEY_ALARMS_JSON, kept.toString()).apply()
        } catch (_: Exception) {}
    }

    private fun scheduleSystemAlarm(
        context: Context,
        id: Int,
        alarmType: String,
        prayerKey: String,
        title: String,
        body: String,
        soundName: String,
        triggerAtMillis: Long,
        dateKey: String
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, NativeAlarmReceiver::class.java).apply {
            action = "com.muslimhabit.TRIGGER_NATIVE_ALARM"
            putExtra(AlarmAudioService.EXTRA_ALARM_ID, id)
            putExtra(AlarmAudioService.EXTRA_ALARM_TYPE, alarmType)
            putExtra(AlarmAudioService.EXTRA_PRAYER_KEY, prayerKey)
            putExtra(AlarmAudioService.EXTRA_TITLE, title)
            putExtra(AlarmAudioService.EXTRA_BODY, body)
            putExtra(AlarmAudioService.EXTRA_SOUND_NAME, soundName)
            putExtra("date_key", dateKey)
        }

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
            } else {
                // setAlarmClock paling tahan terhadap Doze & MIUI/HyperOS battery optimization
                val showIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
                    PendingIntent.getActivity(
                        context,
                        id,
                        it,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    )
                }
                val info = AlarmManager.AlarmClockInfo(triggerAtMillis, showIntent)
                alarmManager.setAlarmClock(info, pendingIntent)
            }
        } catch (_: SecurityException) {
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
        } catch (_: Exception) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
            }
        }
    }

    private fun saveAlarmToStorage(
        context: Context,
        id: Int,
        alarmType: String,
        prayerKey: String,
        title: String,
        body: String,
        soundName: String,
        triggerAtMillis: Long,
        dateKey: String
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_ALARMS_JSON, "[]") ?: "[]"
        val updated = JSONArray()
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val item = arr.getJSONObject(i)
                if (item.optInt("id") != id) {
                    updated.put(item)
                }
            }
        } catch (_: Exception) {}

        val newObj = JSONObject().apply {
            put("id", id)
            put("alarmType", alarmType)
            put("prayerKey", prayerKey)
            put("title", title)
            put("body", body)
            put("soundName", soundName)
            put("triggerAtMillis", triggerAtMillis)
            put("dateKey", dateKey)
        }
        updated.put(newObj)
        prefs.edit().putString(KEY_ALARMS_JSON, updated.toString()).apply()
    }

    private fun removeAlarmFromStorage(context: Context, id: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_ALARMS_JSON, null) ?: return
        val updated = JSONArray()
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val item = arr.getJSONObject(i)
                if (item.optInt("id") != id) {
                    updated.put(item)
                }
            }
            prefs.edit().putString(KEY_ALARMS_JSON, updated.toString()).apply()
        } catch (_: Exception) {}
    }
}
