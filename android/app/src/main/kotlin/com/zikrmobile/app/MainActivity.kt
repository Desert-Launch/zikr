package com.zikrmobile.app

import com.ryanheise.audioservice.AudioServiceActivity
import com.zikrmobile.app.adhan.AdhanAlarmPlugin
import com.zikrmobile.app.adhan.AdhanAlarmVolume
import com.zikrmobile.app.maps.MapsSdkPlugin
import com.zikrmobile.app.reminder.ReminderSoundPlugin
import com.zikrmobile.app.widget.PrayerLockScreenPlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Force-stopping the app mid-adhan kills the playback service without
        // running any of its stop paths, so the raised ALARM volume would stay
        // raised indefinitely. Opening the app is the soonest the user can
        // reach us again — heal it here rather than waiting for the next adhan.
        AdhanAlarmVolume.restoreIfPending(applicationContext)
        // Bridge for arming the native full-adhan alarms (Android background
        // auto-play). Only registered on the UI engine — background isolates
        // gracefully fall back to the notification-sound path.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AdhanAlarmPlugin.CHANNEL)
            .setMethodCallHandler(AdhanAlarmPlugin(applicationContext))
        // Bridge for the reminder clips the app plays itself, so a reminder can
        // still be heard while the phone is silenced — a notification channel's
        // sound can't (see ReminderSoundScheduler).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ReminderSoundPlugin.CHANNEL)
            .setMethodCallHandler(ReminderSoundPlugin(applicationContext))
        // Lets the mosques screen check the manifest has a Maps SDK key before
        // it builds a map — a map without one crashes the app.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MapsSdkPlugin.CHANNEL)
            .setMethodCallHandler(MapsSdkPlugin(applicationContext))
        // Settings switch for the ongoing prayer-times notification on the lock
        // screen (see PrayerLockNotification).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PrayerLockScreenPlugin.CHANNEL)
            .setMethodCallHandler(PrayerLockScreenPlugin(applicationContext))
    }
}
