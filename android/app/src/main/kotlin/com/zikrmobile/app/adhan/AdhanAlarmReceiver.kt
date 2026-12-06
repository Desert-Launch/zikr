package com.zikrmobile.app.adhan

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.content.ContextCompat
import com.zikrmobile.app.widget.PrayerWidgetProvider

/**
 * Fired by [AdhanAlarmScheduler]'s exact alarm at a prayer time. Starts the
 * foreground [AdhanPlaybackService] to play the full adhan, then forgets the
 * just-fired alarm so a later reboot re-arm doesn't replay a past prayer.
 */
class AdhanAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(AdhanAlarmScheduler.EXTRA_ID, 0)
        val service = Intent(context, AdhanPlaybackService::class.java).apply {
            putExtra(AdhanAlarmScheduler.EXTRA_ID, id)
            putExtra(AdhanAlarmScheduler.EXTRA_RAW, intent.getStringExtra(AdhanAlarmScheduler.EXTRA_RAW))
            putExtra(AdhanAlarmScheduler.EXTRA_TITLE, intent.getStringExtra(AdhanAlarmScheduler.EXTRA_TITLE))
            putExtra(AdhanAlarmScheduler.EXTRA_BODY, intent.getStringExtra(AdhanAlarmScheduler.EXTRA_BODY))
            putExtra(AdhanAlarmScheduler.EXTRA_STOP, intent.getStringExtra(AdhanAlarmScheduler.EXTRA_STOP))
            putExtra(AdhanAlarmScheduler.EXTRA_OPEN, intent.getStringExtra(AdhanAlarmScheduler.EXTRA_OPEN))
            putExtra(AdhanAlarmScheduler.EXTRA_PRAYER, intent.getStringExtra(AdhanAlarmScheduler.EXTRA_PRAYER))
            putExtra(
                AdhanAlarmScheduler.EXTRA_FULLSCREEN,
                intent.getBooleanExtra(AdhanAlarmScheduler.EXTRA_FULLSCREEN, true),
            )
            putExtra(
                AdhanAlarmScheduler.EXTRA_VOLUME,
                intent.getIntExtra(
                    AdhanAlarmScheduler.EXTRA_VOLUME,
                    AdhanAlarmScheduler.DEFAULT_VOLUME,
                ),
            )
            putExtra(
                AdhanAlarmScheduler.EXTRA_VIBRATE,
                intent.getBooleanExtra(AdhanAlarmScheduler.EXTRA_VIBRATE, false),
            )
            putExtra(
                AdhanAlarmScheduler.EXTRA_DUA,
                intent.getBooleanExtra(AdhanAlarmScheduler.EXTRA_DUA, true),
            )
        }
        // Starting an FGS from an exact-alarm broadcast is an allowed background
        // start (the "alarms & timers" exemption) on Android 12+.
        ContextCompat.startForegroundService(context, service)
        AdhanAlarmScheduler.cancel(context, id)

        // An alarm clock lands on the salah even when Doze, a standby bucket or
        // Samsung's sleeping apps hold the widget's own boundary alarm back, so
        // it also moves the widget and the lock-screen countdown to the next
        // prayer — otherwise that countdown runs on past zero.
        try {
            PrayerWidgetProvider.refreshAll(context)
        } catch (_: Exception) {
            // A redraw must never cost the adhan; the boundary alarm retries.
        }
    }
}
