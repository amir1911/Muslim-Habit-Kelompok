package com.muslimhabit.muslim_habit

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.content.ContextCompat

class NativeAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(AlarmAudioService.EXTRA_ALARM_ID, 999)
        val alarmType = intent.getStringExtra(AlarmAudioService.EXTRA_ALARM_TYPE) ?: "adzan"
        val prayerKey = intent.getStringExtra(AlarmAudioService.EXTRA_PRAYER_KEY) ?: ""
        val title = intent.getStringExtra(AlarmAudioService.EXTRA_TITLE) ?: "Muslim Habbit"
        val body = intent.getStringExtra(AlarmAudioService.EXTRA_BODY) ?: ""
        val soundName = intent.getStringExtra(AlarmAudioService.EXTRA_SOUND_NAME) ?: "adzan"
        val dateKey = intent.getStringExtra("date_key") ?: ""

        // Cegah pemutaran ganda untuk jadwal yang sama pada hari yang sama
        val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        if (dateKey.isNotEmpty()) {
            val dedupKey = if (alarmType == "adzan" && prayerKey.isNotEmpty()) {
                "flutter.adzan_played_${dateKey}_${prayerKey.lowercase()}"
            } else {
                "flutter.alarm_played_${dateKey}_$id"
            }

            if (flutterPrefs.contains(dedupKey)) {
                return
            }
            flutterPrefs.edit().putString(dedupKey, System.currentTimeMillis().toString()).apply()
        }

        val serviceIntent = Intent(context, AlarmAudioService::class.java).apply {
            action = AlarmAudioService.ACTION_START
            putExtra(AlarmAudioService.EXTRA_ALARM_ID, id)
            putExtra(AlarmAudioService.EXTRA_ALARM_TYPE, alarmType)
            putExtra(AlarmAudioService.EXTRA_PRAYER_KEY, prayerKey)
            putExtra(AlarmAudioService.EXTRA_TITLE, title)
            putExtra(AlarmAudioService.EXTRA_BODY, body)
            putExtra(AlarmAudioService.EXTRA_SOUND_NAME, soundName)
        }

        ContextCompat.startForegroundService(context, serviceIntent)
    }
}
