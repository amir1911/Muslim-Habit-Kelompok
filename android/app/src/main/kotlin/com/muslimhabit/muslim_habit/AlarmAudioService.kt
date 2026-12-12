package com.muslimhabit.muslim_habit

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat

class AlarmAudioService : Service() {

    companion object {
        const val CHANNEL_ID = "muslimhabit_alarm_playback_v1"
        const val ACTION_START = "com.muslimhabit.ALARM_START"
        const val ACTION_STOP = "com.muslimhabit.ALARM_STOP"
        const val ACTION_SNOOZE = "com.muslimhabit.ALARM_SNOOZE"

        const val EXTRA_ALARM_ID = "alarm_id"
        const val EXTRA_ALARM_TYPE = "alarm_type" // "adzan" or "alarm"
        const val EXTRA_PRAYER_KEY = "prayer_key"
        const val EXTRA_TITLE = "title"
        const val EXTRA_BODY = "body"
        const val EXTRA_SOUND_NAME = "sound_name"

        /** Alarm yang tidak dimatikan berhenti sendiri setelah 2 menit. */
        private const val ALARM_AUTO_STOP_MS = 2 * 60 * 1000L
    }

    private val handler = Handler(Looper.getMainLooper())
    private val autoStop = Runnable { stopPlaybackAndKeepNotification(stoppedByUser = false) }

    private var mediaPlayer: MediaPlayer? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var currentNotifId: Int = 999
    private var currentTitle: String = "Muslim Habbit"
    private var currentBody: String = ""
    private var currentAlarmType: String = "adzan"
    private var currentPrayerKey: String = ""
    private var currentSoundName: String = "adzan"

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopPlaybackAndKeepNotification(stoppedByUser = true)
                return START_NOT_STICKY
            }
            ACTION_SNOOZE -> {
                handleSnooze()
                return START_NOT_STICKY
            }
            ACTION_START, null -> {
                val alarmId = intent?.getIntExtra(EXTRA_ALARM_ID, 999) ?: 999
                val alarmType = intent?.getStringExtra(EXTRA_ALARM_TYPE) ?: "adzan"
                val prayerKey = intent?.getStringExtra(EXTRA_PRAYER_KEY) ?: ""
                val title = intent?.getStringExtra(EXTRA_TITLE) ?: "Muslim Habbit"
                val body = intent?.getStringExtra(EXTRA_BODY) ?: ""
                val soundName = intent?.getStringExtra(EXTRA_SOUND_NAME) ?: "adzan"

                startPlayback(alarmId, alarmType, prayerKey, title, body, soundName)
            }
        }
        return START_NOT_STICKY
    }

    private fun startPlayback(
        alarmId: Int,
        alarmType: String,
        prayerKey: String,
        title: String,
        body: String,
        soundName: String
    ) {
        currentNotifId = if (alarmType == "adzan") 999 else alarmId
        currentTitle = title
        currentBody = body
        currentAlarmType = alarmType
        currentPrayerKey = prayerKey
        currentSoundName = soundName

        createNotificationChannel()
        val notif = buildPlayingNotification(currentNotifId, alarmType, title, body)
        startForeground(currentNotifId, notif)

        acquireWakeLock()
        releaseMediaPlayer()

        try {
            val resId = resolveRawSoundResId(soundName)
            val uri = Uri.parse("android.resource://$packageName/$resId")
            mediaPlayer = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                setDataSource(applicationContext, uri)
                // Nada alarm diulang; suara yang berisi adzan cukup sekali.
                isLooping = (alarmType == "alarm" && !soundName.contains("adzan"))
                setOnCompletionListener {
                    stopPlaybackAndKeepNotification(stoppedByUser = false)
                }
                setOnErrorListener { _, _, _ ->
                    stopPlaybackAndKeepNotification(stoppedByUser = false)
                    true
                }
                prepare()
                start()
            }
            handler.removeCallbacks(autoStop)
            if (alarmType == "alarm") handler.postDelayed(autoStop, ALARM_AUTO_STOP_MS)
        } catch (e: Exception) {
            e.printStackTrace()
            stopPlaybackAndKeepNotification(stoppedByUser = false)
        }
    }

    private fun stopPlaybackAndKeepNotification(stoppedByUser: Boolean) {
        handler.removeCallbacks(autoStop)
        releaseMediaPlayer()
        releaseWakeLock()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_DETACH)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }

        // Tetap tampilkan notifikasi agar pengguna masih bisa melihat informasi waktu shalat/alarm
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val openAppIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPending = PendingIntent.getActivity(
            this,
            currentNotifId,
            openAppIntent ?: Intent(),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val statusSuffix = if (currentAlarmType == "adzan") {
            if (stoppedByUser) "Suara adzan dihentikan. Selamat menunaikan ibadah salat."
            else "Adzan telah selesai. Selamat menunaikan ibadah salat."
        } else {
            if (stoppedByUser) "Alarm dihentikan." else currentBody
        }

        val updatedNotif = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.launcher_icon)
            .setContentTitle(currentTitle)
            .setContentText(statusSuffix)
            .setStyle(NotificationCompat.BigTextStyle().bigText(statusSuffix))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(false)
            .setAutoCancel(true)
            .setSilent(true)
            .setContentIntent(contentPending)
            .build()

        manager.notify(currentNotifId, updatedNotif)
        stopSelf()
    }

    private fun handleSnooze() {
        handler.removeCallbacks(autoStop)
        releaseMediaPlayer()
        releaseWakeLock()

        val snoozeTriggerAt = System.currentTimeMillis() + 5 * 60 * 1000L
        val snoozeId = (currentNotifId + 50000)
        val cal = java.util.Calendar.getInstance()
        val dateKey = String.format(
            java.util.Locale.US,
            "%04d-%02d-%02d",
            cal.get(java.util.Calendar.YEAR),
            cal.get(java.util.Calendar.MONTH) + 1,
            cal.get(java.util.Calendar.DAY_OF_MONTH)
        )

        NativeAlarmScheduler.scheduleAlarm(
            context = applicationContext,
            id = snoozeId,
            alarmType = currentAlarmType,
            prayerKey = "${currentPrayerKey}_snooze",
            title = "$currentTitle (Tunda 5 Menit)",
            body = currentBody,
            soundName = currentSoundName,
            triggerAtMillis = snoozeTriggerAt,
            dateKey = dateKey
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_DETACH)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val snoozeNotif = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.launcher_icon)
            .setContentTitle("$currentTitle — Ditunda")
            .setContentText("Alarm akan berbunyi kembali dalam 5 menit.")
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setOngoing(false)
            .setAutoCancel(true)
            .setSilent(true)
            .build()
        manager.notify(currentNotifId, snoozeNotif)
        stopSelf()
    }

    private fun buildPlayingNotification(
        notifId: Int,
        alarmType: String,
        title: String,
        body: String
    ): Notification {
        val openAppIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPending = PendingIntent.getActivity(
            this,
            notifId,
            openAppIntent ?: Intent(),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val stopIntent = Intent(this, AlarmAudioService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPending = PendingIntent.getService(
            this,
            notifId + 10000,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val stopLabel = if (alarmType == "adzan") "Hentikan Adzan" else "Hentikan"

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.launcher_icon)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setSilent(true) // Audio diputar langsung oleh MediaPlayer USAGE_ALARM
            .setContentIntent(contentPending)
            .setFullScreenIntent(contentPending, true)
            .addAction(0, stopLabel, stopPending)

        if (alarmType == "alarm") {
            val snoozeIntent = Intent(this, AlarmAudioService::class.java).apply {
                action = ACTION_SNOOZE
            }
            val snoozePending = PendingIntent.getService(
                this,
                notifId + 20000,
                snoozeIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            builder.addAction(0, "Tunda 5 Menit", snoozePending)
        }

        return builder.build()
    }

    private fun resolveRawSoundResId(soundName: String): Int {
        val normalized = soundName.lowercase().trim()
        val candidate = when (normalized) {
            "adzan_shubuh", "adzan shubuh" -> R.raw.adzan_shubuh
            "bedug", "bedug_sahur" -> R.raw.bedug
            "nada_lembut" -> R.raw.nada_lembut
            "bel_tradisional" -> R.raw.bel_tradisional
            "genta_islami" -> R.raw.genta_islami
            "kentongan_sahur" -> R.raw.kentongan_sahur
            "bedug_adzan" -> R.raw.bedug_adzan
            else -> R.raw.adzan
        }
        return candidate
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (manager.getNotificationChannel(CHANNEL_ID) == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Adzan & Alarm Muslim Habbit",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Notifikasi aktif saat adzan atau alarm sedang berbunyi"
                    setSound(null, null)
                    enableVibration(true)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                manager.createNotificationChannel(channel)
            }
        }
    }

    private fun acquireWakeLock() {
        try {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "MuslimHabit::AlarmAudioWakeLock"
            ).apply {
                acquire(10 * 60 * 1000L) // Maksimal 10 menit demi keamanan baterai
            }
        } catch (_: Exception) {}
    }

    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {}
        wakeLock = null
    }

    private fun releaseMediaPlayer() {
        try {
            mediaPlayer?.let {
                if (it.isPlaying) it.stop()
                it.reset()
                it.release()
            }
        } catch (_: Exception) {}
        mediaPlayer = null
    }

    override fun onDestroy() {
        handler.removeCallbacks(autoStop)
        releaseMediaPlayer()
        releaseWakeLock()
        super.onDestroy()
    }
}
