package com.zikrmobile.app.adhan

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.content.Context
import android.os.Build
import android.os.Process
import android.os.SystemClock
import android.provider.Settings

/**
 * Answers one question at app start: are the alarms this app armed last time
 * still armed?
 *
 * Every scheduled notification and adhan alarm lives in AlarmManager, and
 * AlarmManager has no read-back. What Dart *can* read — flutter_local_notifications'
 * pending list, and [AdhanAlarmScheduler]'s mirror — is the app's own record
 * in SharedPreferences, which a force-stop or a reboot leaves intact while
 * wiping the alarms themselves. So the safe default is to re-arm everything on
 * every cold start, and on OEMs that kill the process all day that meant
 * rewriting a hundred-odd alarms many times a day.
 *
 * This records when the window was last fully re-armed ([markArmed]) and, at
 * the next start, checks every way the alarms could have been lost since
 * ([survived]). Only a "yes" on every count lets Dart trust its records and
 * skip the re-arm; anything uncertain falls back to re-arming.
 *
 * The force-stop check is the one WorkManager uses for the same problem: the
 * process exit history, which records a force-stop as REASON_USER_REQUESTED.
 * Its blind spot — a force-stop that finds no process running leaves no exit
 * record — is closed on Android 15+ by ApplicationStartInfo, and bounded
 * everywhere else by [MAX_AGE_MS]: the trust never outlives it, so a full
 * re-arm still happens at least that often.
 */
object AlarmContinuity {
    private const val PREFS = "alarm_continuity"
    private const val KEY_BOOT_COUNT = "bootCount"
    private const val KEY_ARMED_ELAPSED = "armedElapsed"
    private const val KEY_ARMED_WALL = "armedWall"

    /** How long a full re-arm is trusted before the next cold start redoes it. */
    private const val MAX_AGE_MS = 6 * 60 * 60 * 1000L

    /**
     * Exit reasons that can take the app's alarms with them: a force-stop (by
     * the user, Settings or an OEM cleaner), the user being stopped, a
     * permission revoke, the package being disabled or updated, and the
     * unknown — which is where a system-server restart would land.
     */
    private val alarmClearingExits = setOf(
        ApplicationExitInfo.REASON_UNKNOWN,
        ApplicationExitInfo.REASON_PERMISSION_CHANGE,
        ApplicationExitInfo.REASON_USER_REQUESTED,
        ApplicationExitInfo.REASON_USER_STOPPED,
        ApplicationExitInfo.REASON_PACKAGE_STATE_CHANGE,
        ApplicationExitInfo.REASON_PACKAGE_UPDATED,
    )

    /** Records that every alarm in the window was armed just now. */
    fun markArmed(context: Context) {
        val boot = bootCount(context)
        val editor = prefs(context).edit()
        if (boot == null) {
            // Without a boot count a reboot can't be told apart, so nothing
            // recorded here could ever be trusted — leave nothing to trust.
            editor.clear()
        } else {
            editor
                .putInt(KEY_BOOT_COUNT, boot)
                .putLong(KEY_ARMED_ELAPSED, SystemClock.elapsedRealtime())
                .putLong(KEY_ARMED_WALL, System.currentTimeMillis())
        }
        editor.apply()
    }

    /**
     * True only when the alarms recorded by [markArmed] are known to still be
     * armed: same boot, within [MAX_AGE_MS], no app update since, no exit that
     * clears alarms since, and (Android 15+) this start did not follow a
     * force-stop. Below Android 11 there is no exit history, so never.
     */
    fun survived(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        val prefs = prefs(context)
        val boot = bootCount(context) ?: return false
        if (prefs.getInt(KEY_BOOT_COUNT, -1) != boot) return false

        // Elapsed time, not wall time, for the age: it can't be moved by the
        // user changing the clock, and within one boot it never goes back.
        val armedElapsed = prefs.getLong(KEY_ARMED_ELAPSED, -1L)
        if (armedElapsed < 0) return false
        val age = SystemClock.elapsedRealtime() - armedElapsed
        if (age < 0 || age > MAX_AGE_MS) return false

        // Exit and update times are wall-clock, so compare against wall time.
        val armedWall = prefs.getLong(KEY_ARMED_WALL, -1L)
        if (armedWall < 0) return false
        if (updatedSince(context, armedWall)) return false
        if (clearingExitSince(context, armedWall)) return false
        if (startedFromForceStop(context)) return false
        return true
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** Increments on every boot; how a reboot since [markArmed] is spotted. */
    private fun bootCount(context: Context): Int? = try {
        Settings.Global.getInt(context.contentResolver, Settings.Global.BOOT_COUNT)
    } catch (e: Settings.SettingNotFoundException) {
        null
    }

    @Suppress("DEPRECATION") // The PackageInfoFlags overload is API 33+.
    private fun updatedSince(context: Context, sinceWall: Long): Boolean = try {
        context.packageManager.getPackageInfo(context.packageName, 0).lastUpdateTime > sinceWall
    } catch (e: Exception) {
        true
    }

    private fun clearingExitSince(context: Context, sinceWall: Long): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return true
        return try {
            val am = context.getSystemService(ActivityManager::class.java) ?: return true
            am.getHistoricalProcessExitReasons(null, 0, 0).any {
                it.timestamp >= sinceWall && it.reason in alarmClearingExits
            }
        } catch (e: Exception) {
            true
        }
    }

    /**
     * Android 15+ says outright whether this process was started out of the
     * stopped state — the one force-stop the exit history can't show, since
     * there was no process to record an exit for.
     */
    private fun startedFromForceStop(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.VANILLA_ICE_CREAM) return false
        return try {
            val am = context.getSystemService(ActivityManager::class.java) ?: return true
            val current = am.getHistoricalProcessStartReasons(5)
                .firstOrNull { it.pid == Process.myPid() }
            current?.wasForceStopped() == true
        } catch (e: Exception) {
            true
        }
    }
}
