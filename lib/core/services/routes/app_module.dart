import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:quran/core/cubits/cb_theme.dart';
import 'package:quran/core/data/sources/local/box_app_settings.dart';
import 'package:quran/core/services/home_widget/home_widget_router.dart';
import 'package:quran/core/services/mock_backend/mock_database.dart';
import 'package:quran/core/services/mock_backend/mock_interceptor.dart';
import 'package:quran/core/services/network/base_dio.dart';
import 'package:quran/core/services/notifications/in_app_notification_watcher.dart';
import 'package:quran/core/services/notifications/init/init_notifications_service.dart';
import 'package:quran/core/services/notifications/notification_box/box_notifications.dart';
import 'package:quran/core/services/notifications/notification_box/ds_notification.dart';
import 'package:quran/core/services/notifications/notification_router.dart';
import 'package:quran/core/services/notifications/notifications_service.dart';
import 'package:quran/core/services/notifications/scheduled_alert_registry.dart';
import 'package:quran/core/services/review/review_prompter.dart';
import 'package:quran/core/services/routes/routes_names.dart';
import 'package:quran/modules/adhan/adhan_module.dart';
import 'package:quran/modules/adhan/data/datasources/local/ds_local_adhan.dart';
import 'package:quran/modules/adhan/data/datasources/remote/ds_remote_adhan.dart';
import 'package:quran/modules/adhan/data/repos/r_impl_adhan.dart';
import 'package:quran/modules/adhan/data/sources/local/box_adhan_download.dart';
import 'package:quran/modules/adhan/data/sources/local/box_adhan_preference.dart';
import 'package:quran/modules/adhan/data/sources/local/box_adhan_settings.dart';
import 'package:quran/modules/adhan/domain/repos/r_adhan.dart';
import 'package:quran/modules/adhan/domain/usecases/uc_delete_adhan_voice.dart';
import 'package:quran/modules/adhan/domain/usecases/uc_download_adhan_voice.dart';
import 'package:quran/modules/adhan/domain/usecases/uc_fetch_adhan_catalog.dart';
import 'package:quran/modules/adhan/presentation/cubits/cb_adhan_download.dart';
import 'package:quran/modules/adhan/presentation/cubits/cb_adhan_player.dart';
import 'package:quran/modules/adhan/presentation/cubits/cb_adhan_settings.dart';
import 'package:quran/modules/adhan/services/adhan_audio_alarms.dart';
import 'package:quran/modules/adhan/services/adhan_bootstrap.dart';
import 'package:quran/modules/adhan/services/adhan_scheduler.dart';
import 'package:quran/modules/app_update/data/datasources/local/ds_local_app_info.dart';
import 'package:quran/modules/app_update/data/datasources/remote/ds_play_update.dart';
import 'package:quran/modules/app_update/data/datasources/remote/ds_remote_app_store.dart';
import 'package:quran/modules/app_update/data/repos/r_impl_app_update.dart';
import 'package:quran/modules/app_update/domain/repos/r_app_update.dart';
import 'package:quran/modules/app_update/domain/usecases/uc_check_app_update.dart';
import 'package:quran/modules/app_update/presentation/cubits/cb_app_update.dart';
import 'package:quran/modules/auth/auth_module.dart';
import 'package:quran/modules/auth/data/datasources/remote/ds_remote_auth.dart';
import 'package:quran/modules/auth/data/repos/r_impl_auth.dart';
import 'package:quran/modules/auth/data/sources/local/box_auth_token.dart';
import 'package:quran/modules/auth/data/sources/local/box_user.dart';
import 'package:quran/modules/auth/domain/repos/r_auth.dart';
import 'package:quran/modules/auth/domain/usecases/uc_get_current_user.dart';
import 'package:quran/modules/auth/domain/usecases/uc_is_logged_in.dart';
import 'package:quran/modules/auth/domain/usecases/uc_logout.dart';
import 'package:quran/modules/auth/presentation/cubits/cb_auth.dart';
import 'package:quran/modules/azkar/azkar_module.dart';
import 'package:quran/modules/azkar/data/datasources/local/ds_local_azkar.dart';
import 'package:quran/modules/azkar/data/sources/local/box_azkar_category_favorite.dart';
import 'package:quran/modules/azkar/data/sources/local/box_azkar_favorite.dart';
import 'package:quran/modules/azkar/data/sources/local/box_azkar_progress.dart';
import 'package:quran/modules/home/home_module.dart';
import 'package:quran/modules/khatma/data/datasources/local/ds_local_khatma.dart';
import 'package:quran/modules/khatma/data/sources/local/box_khatma_completion.dart';
import 'package:quran/modules/khatma/data/sources/local/box_khatma_day.dart';
import 'package:quran/modules/khatma/data/sources/local/box_khatma_plan.dart';
import 'package:quran/modules/khatma/khatma_module.dart';
import 'package:quran/modules/khatma/presentation/cubits/cb_khatma.dart';
import 'package:quran/modules/legal/legal_module.dart';
import 'package:quran/modules/live/live_module.dart';
import 'package:quran/modules/mosques/mosques_module.dart';
import 'package:quran/modules/onboarding/onboarding_module.dart';
import 'package:quran/modules/prayer/data/datasources/local/ds_last_location.dart';
import 'package:quran/modules/prayer/data/datasources/local/ds_location.dart';
import 'package:quran/modules/prayer/data/datasources/local/ds_prayer_calendar_cache.dart';
import 'package:quran/modules/prayer/data/datasources/local/ds_prayer_lock_screen.dart';
import 'package:quran/modules/prayer/data/datasources/local/ds_prayer_methods_cache.dart';
import 'package:quran/modules/prayer/data/datasources/local/ds_prayer_widget.dart';
import 'package:quran/modules/prayer/data/datasources/remote/ds_remote_prayer.dart';
import 'package:quran/modules/prayer/data/repos/r_impl_prayer.dart';
import 'package:quran/modules/prayer/data/sources/local/box_prayer_settings.dart';
import 'package:quran/modules/prayer/domain/repos/r_prayer.dart';
import 'package:quran/modules/prayer/domain/usecases/uc_get_calculation_methods.dart';
import 'package:quran/modules/prayer/domain/usecases/uc_get_prayer_calendar.dart';
import 'package:quran/modules/prayer/domain/usecases/uc_get_prayer_day.dart';
import 'package:quran/modules/prayer/prayer_module.dart';
import 'package:quran/modules/prayer/presentation/cubits/cb_prayer_lock_screen.dart';
import 'package:quran/modules/prayer/presentation/cubits/cb_prayer_times.dart';
import 'package:quran/modules/prayer/services/prayer_times_service.dart';
import 'package:quran/modules/qibla/qibla_module.dart';
import 'package:quran/modules/prayer/services/prayer_widget_publisher.dart';
import 'package:quran/modules/quran/data/datasources/local/ds_local_audio_files.dart';
import 'package:quran/modules/quran/data/datasources/local/ds_local_playback_prefs.dart';
import 'package:quran/modules/quran/data/datasources/local/ds_local_quran.dart';
import 'package:quran/modules/quran/data/datasources/local/ds_local_reciters.dart';
import 'package:quran/modules/quran/data/datasources/local/ds_local_settings.dart';
import 'package:quran/modules/quran/data/datasources/local/ds_local_tafsir.dart';
import 'package:quran/modules/quran/data/datasources/local/ds_qpc_v4_data.dart';
import 'package:quran/modules/quran/data/datasources/local/ds_qpc_v4_font_loader.dart';
import 'package:quran/modules/quran/data/datasources/remote/ds_audio_downloader.dart';
import 'package:quran/modules/quran/data/datasources/remote/ds_remote_audio.dart';
import 'package:quran/modules/quran/data/datasources/remote/ds_remote_tafsir.dart';
import 'package:quran/modules/quran/data/repos/r_impl_audio_downloads.dart';
import 'package:quran/modules/quran/data/repos/r_impl_playback_prefs.dart';
import 'package:quran/modules/quran/data/repos/r_impl_quran.dart';
import 'package:quran/modules/quran/data/repos/r_impl_reciter.dart';
import 'package:quran/modules/quran/data/repos/r_impl_tafsir.dart';
import 'package:quran/modules/quran/data/sources/local/box_playback_prefs.dart';
import 'package:quran/modules/quran/data/sources/local/box_reciter_pref.dart';
import 'package:quran/modules/quran/data/sources/local/box_tafsir.dart';
import 'package:quran/modules/quran/domain/repos/r_audio_downloads.dart';
import 'package:quran/modules/quran/domain/repos/r_playback_prefs.dart';
import 'package:quran/modules/quran/domain/repos/r_quran.dart';
import 'package:quran/modules/quran/domain/repos/r_reciter.dart';
import 'package:quran/modules/quran/domain/usecases/uc_download_surah.dart';
import 'package:quran/modules/quran/domain/usecases/uc_ensure_ayah_downloaded.dart';
import 'package:quran/modules/quran/domain/usecases/uc_get_daily_verse.dart';
import 'package:quran/modules/quran/domain/usecases/uc_get_playback_prefs.dart';
import 'package:quran/modules/quran/domain/usecases/uc_get_reciters.dart';
import 'package:quran/modules/quran/domain/usecases/uc_get_surah_status.dart';
import 'package:quran/modules/quran/domain/usecases/uc_resolve_ayah_source.dart';
import 'package:quran/modules/quran/domain/usecases/uc_save_playback_prefs.dart';
import 'package:quran/modules/quran/domain/usecases/uc_set_active_reciter.dart';
import 'package:quran/modules/quran/presentation/cubits/cb_audio_player.dart';
import 'package:quran/modules/quran/presentation/cubits/cb_daily_verse.dart';
import 'package:quran/modules/quran/presentation/cubits/cb_reciter.dart';
import 'package:quran/modules/quran/quran_module.dart';
import 'package:quran/modules/quran/services/basmalah_bootstrap.dart';
import 'package:quran/modules/quran/services/tafsir_bootstrap.dart';
import 'package:quran/modules/radio/presentation/cubits/cb_radio_player.dart';
import 'package:quran/modules/radio/radio_module.dart';
import 'package:quran/modules/recite/recite_module.dart';
import 'package:quran/modules/reminders/data/sources/local/box_reminders.dart';
import 'package:quran/modules/reminders/presentation/cubits/cb_reminders.dart';
import 'package:quran/modules/reminders/reminders_module.dart';
import 'package:quran/modules/settings/data/sources/local/box_theme_pref.dart';
import 'package:quran/modules/settings/settings_module.dart';
import 'package:quran/modules/tasbih/data/datasources/local/ds_hourly_tasbih.dart';
import 'package:quran/modules/tasbih/data/datasources/local/ds_salawat_reminder.dart';
import 'package:quran/modules/tasbih/data/sources/local/box_tasbih_counter.dart';
import 'package:quran/modules/tasbih/data/sources/local/box_tasbih_history.dart';
import 'package:quran/modules/tasbih/presentation/cubits/cb_salawat.dart';
import 'package:quran/modules/tasbih/presentation/cubits/cb_tasbih.dart';
import 'package:quran/modules/tasbih/tasbih_module.dart';
import 'package:quran/presentation/sn_splash.dart';

/// Root [Module]. Hosts app-wide singletons and mounts all feature modules.
///
/// CBAuth is needed at app boot (before any feature route is navigated), so
/// its full dependency chain — boxes → DS → repo → use cases — lives here.
/// AuthModule registers only the per-screen form cubits and the use cases
/// that exclusively serve them (login/register/forgot/reset).
class AppModule extends Module {
  @override
  void binds(Injector i) {
    // Hive box singletons (shared across modules)
    i.addSingleton<BoxAppSettings>(BoxAppSettings.new);
    i.addSingleton<BoxThemePref>(BoxThemePref.new);
    i.addSingleton<BoxUser>(BoxUser.new);
    i.addSingleton<BoxAuthToken>(BoxAuthToken.new);
    i.addSingleton<BoxPrayerSettings>(BoxPrayerSettings.new);
    i.addSingleton<BoxAdhanPreference>(BoxAdhanPreference.new);
    i.addSingleton<BoxAdhanSettings>(BoxAdhanSettings.new);
    i.addSingleton<BoxAdhanDownload>(BoxAdhanDownload.new);
    i.addSingleton<BoxAzkarFavorite>(BoxAzkarFavorite.new);
    i.addSingleton<BoxAzkarCategoryFavorite>(BoxAzkarCategoryFavorite.new);
    i.addSingleton<BoxAzkarProgress>(BoxAzkarProgress.new);
    i.addSingleton<BoxTasbihCounter>(BoxTasbihCounter.new);
    i.addSingleton<BoxTasbihHistory>(BoxTasbihHistory.new);
    i.addSingleton<BoxReminders>(BoxReminders.new);
    i.addSingleton<BoxKhatmaPlan>(BoxKhatmaPlan.new);
    i.addSingleton<BoxKhatmaDay>(BoxKhatmaDay.new);
    i.addSingleton<BoxKhatmaCompletion>(BoxKhatmaCompletion.new);

    // Azkar data source
    i.addSingleton<DSLocalAzkar>(DSLocalAzkar.new);

    // Hourly tasbih scheduler — depends on the notifications service below.
    i.addSingleton<DSHourlyTasbih>(
      () => DSHourlyTasbih(
        i.get<NotificationsService>(),
        i.get<BoxTasbihCounter>(),
        i.get<BoxAppSettings>(),
      ),
    );
    // Salawat reminder scheduler.
    i.addSingleton<DSSalawatReminder>(
      () => DSSalawatReminder(
        i.get<NotificationsService>(),
        i.get<BoxTasbihCounter>(),
        i.get<BoxAppSettings>(),
      ),
    );

    // Adhan
    i.addSingleton<DSLocalAdhan>(DSLocalAdhan.new);
    i.addSingleton<DSLocalKhatma>(DSLocalKhatma.new);

    // Notifications + location (cross-cutting infra)
    i.addSingleton<NotificationRouter>(NotificationRouter.new);
    // In-memory mirror of what's armed with the OS, plus the foreground watcher
    // that turns a firing schedule into an in-app banner. Registered before the
    // service because the service writes into it.
    i.addSingleton<ScheduledAlertRegistry>(ScheduledAlertRegistry.new);
    i.addSingleton<NotificationsService>(
      () => NotificationsService(
        i.get<NotificationRouter>(),
        i.get<ScheduledAlertRegistry>(),
      ),
    );
    i.addSingleton<InAppNotificationWatcher>(
      () => InAppNotificationWatcher(
        i.get<ScheduledAlertRegistry>(),
        i.get<NotificationRouter>(),
      ),
    );
    // Persisted store of scheduled notifications + the JSON-driven init feed
    // (azkar + quran reminders).
    i.addSingleton<BoxNotifications>(BoxNotifications.new);
    i.addSingleton<DSNotification>(
      () => DSNotification(i.get<BoxNotifications>()),
    );
    i.addSingleton<InitNotificationsService>(
      () => InitNotificationsService(
        i.get<NotificationsService>(),
        i.get<DSNotification>(),
        i.get<BoxAppSettings>(),
      ),
    );
    i.addSingleton<DSLocation>(DSLocation.new);

    // Mock backend — registered before BaseDio so the interceptor is wired in.
    i.addSingleton<MockDatabase>(MockDatabase.new);
    i.addSingleton<MockInterceptor>(
      () => MockInterceptor(i.get<MockDatabase>()),
    );

    // Network
    i.addSingleton<BaseDio>(BaseDio.new);

    // Auth data + repo (shared with AuthModule's submodule bindings)
    i.addSingleton<DSRemoteAuth>(() => DSRemoteAuth(i.get<BaseDio>()));
    i.addSingleton<RAuth>(
      () => RImplAuth(
        remote: i.get<DSRemoteAuth>(),
        userBox: i.get<BoxUser>(),
        tokenBox: i.get<BoxAuthToken>(),
      ),
    );

    // Use cases consumed by CBAuth at boot.
    i.add<UCIsLoggedIn>(() => UCIsLoggedIn(i.get<RAuth>()));
    i.add<UCGetCurrentUser>(() => UCGetCurrentUser(i.get<RAuth>()));
    i.add<UCLogout>(() => UCLogout(i.get<RAuth>()));

    // Prayer data + repo (Aladhan remote API). DSRemotePrayer owns its own
    // Dio, so it does not depend on BaseDio.
    i.addSingleton<DSRemotePrayer>(DSRemotePrayer.new);
    i.addSingleton<DSPrayerCalendarCache>(DSPrayerCalendarCache.new);
    i.addSingleton<DSPrayerMethodsCache>(DSPrayerMethodsCache.new);
    i.addSingleton<DSLastLocation>(DSLastLocation.new);
    // Singleton, not a factory: the repo holds a session memo of decoded
    // months, and a fresh instance per resolve would throw that away — the
    // prayer screen, the home card and the scheduler would each re-read Hive
    // for the same month.
    i.addSingleton<RPrayer>(
      () => RImplPrayer(
        remote: i.get<DSRemotePrayer>(),
        cache: i.get<DSPrayerCalendarCache>(),
        methodsCache: i.get<DSPrayerMethodsCache>(),
      ),
    );
    i.add<UCGetPrayerCalendar>(() => UCGetPrayerCalendar(i.get<RPrayer>()));
    i.add<UCGetPrayerDay>(() => UCGetPrayerDay(i.get<RPrayer>()));
    i.add<UCGetCalculationMethods>(
      () => UCGetCalculationMethods(i.get<RPrayer>()),
    );
    // The single assembly point both the prayer screen and the adhan scheduler
    // read through, so what is displayed and what rings can't diverge.
    i.addSingleton<PrayerTimesService>(
      () => PrayerTimesService(
        getCalendar: i.get<UCGetPrayerCalendar>(),
        settings: i.get<BoxPrayerSettings>(),
        lastLocation: i.get<DSLastLocation>(),
      ),
    );
    // Home-screen widget: the plugin sink, the publisher that renders a
    // schedule into it, and the tap router. Singletons so the publisher can
    // coalesce writes and re-render the last schedule on a language switch.
    i.addSingleton<DSPrayerWidget>(DSPrayerWidget.new);
    i.addSingleton<PrayerWidgetPublisher>(
      () => PrayerWidgetPublisher(widget: i.get<DSPrayerWidget>()),
    );
    i.addSingleton<HomeWidgetRouter>(HomeWidgetRouter.new);
    // Its lock-screen twin: on Android an ongoing notification drawn natively
    // from the same snapshot, on iOS the widget's Lock Screen faces. This
    // pair only carries the Settings row (a switch / a how-to).
    i.addSingleton<DSPrayerLockScreen>(DSPrayerLockScreen.new);
    i.addSingleton<CBPrayerLockScreen>(
      () => CBPrayerLockScreen(
        lockScreen: i.get<DSPrayerLockScreen>(),
        notifications: i.get<NotificationsService>(),
      ),
    );

    // Automatic store review ask, run once per cold start from main.dart.
    i.addSingleton<ReviewPrompter>(ReviewPrompter.new);

    // Force update — app-wide: checked on cold start and resume from
    // main.dart, and its gate wraps every route. No routes, so no module.
    i.addSingleton<DSRemoteAppStore>(DSRemoteAppStore.new);
    i.addSingleton<DSPlayUpdate>(DSPlayUpdate.new);
    i.addSingleton<DSLocalAppInfo>(DSLocalAppInfo.new);
    i.addSingleton<RAppUpdate>(
      () => RImplAppUpdate(
        appStore: i.get<DSRemoteAppStore>(),
        play: i.get<DSPlayUpdate>(),
        appInfo: i.get<DSLocalAppInfo>(),
      ),
    );
    i.add<UCCheckAppUpdate>(() => UCCheckAppUpdate(i.get<RAppUpdate>()));
    i.addSingleton<CBAppUpdate>(() => CBAppUpdate(i.get<UCCheckAppUpdate>()));

    // Adhan catalog + download (own Dio, falls back to bundled adhans.json).
    i.addSingleton<DSRemoteAdhan>(DSRemoteAdhan.new);
    i.addSingleton<RAdhan>(
      () => RImplAdhan(
        remote: i.get<DSRemoteAdhan>(),
        local: i.get<DSLocalAdhan>(),
        downloads: i.get<BoxAdhanDownload>(),
      ),
    );
    i.add<UCFetchAdhanCatalog>(() => UCFetchAdhanCatalog(i.get<RAdhan>()));
    i.add<UCDownloadAdhanVoice>(() => UCDownloadAdhanVoice(i.get<RAdhan>()));
    i.add<UCDeleteAdhanVoice>(() => UCDeleteAdhanVoice(i.get<RAdhan>()));

    // Native full-adhan background auto-play bridge (Android).
    i.addSingleton<AdhanAudioAlarms>(AdhanAudioAlarms.new);
    // Rolling adhan-notification scheduler + first-launch bootstrap.
    i.addSingleton<AdhanScheduler>(
      () => AdhanScheduler(
        notifications: i.get<NotificationsService>(),
        location: i.get<DSLocation>(),
        times: i.get<PrayerTimesService>(),
        prayerSettings: i.get<BoxPrayerSettings>(),
        adhanSettings: i.get<BoxAdhanSettings>(),
        adhanPrefs: i.get<BoxAdhanPreference>(),
        local: i.get<DSLocalAdhan>(),
        lastLocation: i.get<DSLastLocation>(),
        audioAlarms: i.get<AdhanAudioAlarms>(),
        initNotifications: i.get<InitNotificationsService>(),
        hourlyZekr: i.get<DSHourlyTasbih>(),
        salawat: i.get<DSSalawatReminder>(),
        widget: i.get<PrayerWidgetPublisher>(),
      ),
    );
    // Owns its own datasource instances rather than QuranModule's: this runs as
    // a boot step in main(), long before the Quran route module is mounted and
    // its binds become resolvable. All four are stateless caches over the
    // bundled catalogue, the audio directory and a pure URL builder, so a
    // second instance costs nothing and shares the same files on disk.
    i.addSingleton<BasmalahBootstrap>(
      () => BasmalahBootstrap(
        catalog: DSLocalReciters(),
        files: DSLocalAudioFiles(),
        remote: DSRemoteAudio(),
        downloader: DSAudioDownloader(),
      ),
    );
    // Same reasoning as BasmalahBootstrap: this runs as a boot step long before
    // QuranModule is mounted, so it owns its instances. The Hive box is shared
    // by name, so what it writes here is exactly what the module reads later.
    i.addSingleton<TafsirBootstrap>(() {
      final box = BoxTafsir();
      return TafsirBootstrap(
        repo: RImplTafsir(DSLocalTafsir(box), DSRemoteTafsir()),
        box: box,
      );
    });
    i.addSingleton<AdhanBootstrap>(
      () => AdhanBootstrap(
        repo: i.get<RAdhan>(),
        settings: i.get<BoxAdhanSettings>(),
        prefs: i.get<BoxAdhanPreference>(),
        local: i.get<DSLocalAdhan>(),
        // Device locale (e.g. ar-EG, ar-SA, en-US) picks the regional default
        // adhan; defaultForLocale degrades gracefully for partial/unknown tags.
        localeTag: WidgetsBinding.instance.platformDispatcher.locale
            .toLanguageTag(),
      ),
    );

    // App-wide cubits / managers
    i.addSingleton<CBTheme>(() => CBTheme(i.get<BoxThemePref>()));
    i.addSingleton<CBAuth>(
      () => CBAuth(
        isLoggedIn: i.get<UCIsLoggedIn>(),
        currentUser: i.get<UCGetCurrentUser>(),
        logout: i.get<UCLogout>(),
      ),
    );
    i.addSingleton<CBPrayerTimes>(
      () => CBPrayerTimes(
        location: i.get<DSLocation>(),
        lastLocation: i.get<DSLastLocation>(),
        times: i.get<PrayerTimesService>(),
        scheduler: i.get<AdhanScheduler>(),
        widget: i.get<PrayerWidgetPublisher>(),
      ),
    );
    // Verse-of-the-day for the home dashboard. Built with a dedicated
    // DSLocalQuran instance so it does not depend on QuranModule's scope
    // (home is loaded before any Quran route is mounted).
    i.addSingleton<CBDailyVerse>(
      () => CBDailyVerse(UCGetDailyVerse(RImplQuran(DSLocalQuran()))),
    );
    i.addSingleton<CBAdhanPlayer>(
      () => CBAdhanPlayer(
        local: i.get<DSLocalAdhan>(),
        prefs: i.get<BoxAdhanPreference>(),
        prayerSettings: i.get<BoxPrayerSettings>(),
        downloads: i.get<BoxAdhanDownload>(),
        settings: i.get<BoxAdhanSettings>(),
        localeTag: WidgetsBinding.instance.platformDispatcher.locale
            .toLanguageTag(),
      ),
    );
    i.addSingleton<CBAdhanDownload>(
      () => CBAdhanDownload(
        download: i.get<UCDownloadAdhanVoice>(),
        delete: i.get<UCDeleteAdhanVoice>(),
        downloads: i.get<BoxAdhanDownload>(),
      ),
    );
    i.addSingleton<CBAdhanSettings>(
      () => CBAdhanSettings(
        adhanSettings: i.get<BoxAdhanSettings>(),
        prayerSettings: i.get<BoxPrayerSettings>(),
        adhanPrefs: i.get<BoxAdhanPreference>(),
        local: i.get<DSLocalAdhan>(),
        notifications: i.get<NotificationsService>(),
        scheduler: i.get<AdhanScheduler>(),
        notificationStore: i.get<DSNotification>(),
        fetchCatalog: i.get<UCFetchAdhanCatalog>(),
        downloadVoice: i.get<UCDownloadAdhanVoice>(),
        downloads: i.get<BoxAdhanDownload>(),
        audioAlarms: i.get<AdhanAudioAlarms>(),
      ),
    );
    i.addSingleton<CBTasbih>(
      () => CBTasbih(
        counterBox: i.get<BoxTasbihCounter>(),
        historyBox: i.get<BoxTasbihHistory>(),
        hourly: i.get<DSHourlyTasbih>(),
        appSettings: i.get<BoxAppSettings>(),
      ),
    );
    i.addSingleton<CBSalawat>(
      () => CBSalawat(
        counterBox: i.get<BoxTasbihCounter>(),
        historyBox: i.get<BoxTasbihHistory>(),
        reminder: i.get<DSSalawatReminder>(),
        appSettings: i.get<BoxAppSettings>(),
      ),
    );
    // Live Quran radio player — app-wide so playback survives leaving the radio
    // screen. Lazy so its AudioPlayer is only created on first radio use.
    i.addLazySingleton<CBRadioPlayer>(CBRadioPlayer.new);
    // Qur'an recitation player — app-wide for the same reason as the radio:
    // playback, its repeat passes and its sleep timer must outlive the Quran
    // screens. It used to be a QuranModule singleton, but Modular unloads that
    // module on pop without closing what it built, so every visit started a
    // new AudioPlayer and orphaned the previous one, still running. Its data
    // stack lives here too, so the in-flight surah downloads it shares with
    // the reciter screens stay one instance. Lazy: nothing is built until the
    // Quran module first asks for it.
    i.addLazySingleton<BoxReciterPref>(BoxReciterPref.new);
    i.addLazySingleton<BoxPlaybackPrefs>(BoxPlaybackPrefs.new);
    i.addLazySingleton<DSLocalQuran>(DSLocalQuran.new);
    i.addLazySingleton<DSLocalSettings>(
      () => DSLocalSettings(i.get<BoxReciterPref>()),
    );
    i.addLazySingleton<DSLocalReciters>(DSLocalReciters.new);
    i.addLazySingleton<DSLocalPlaybackPrefs>(
      () => DSLocalPlaybackPrefs(i.get<BoxPlaybackPrefs>()),
    );
    i.addLazySingleton<DSLocalAudioFiles>(DSLocalAudioFiles.new);
    i.addLazySingleton<DSRemoteAudio>(DSRemoteAudio.new);
    i.addLazySingleton<DSAudioDownloader>(DSAudioDownloader.new);
    // QPC page data and page fonts, app-wide for the same reason: the data
    // takes a large parse and registered fonts can never be unloaded, so a
    // per-visit copy re-parsed the data and re-registered every font on each
    // trip into the reader.
    i.addLazySingleton<DSQpcV4Data>(DSQpcV4Data.new);
    i.addLazySingleton<DSQpcV4FontLoader>(DSQpcV4FontLoader.new);
    i.addLazySingleton<RQuran>(() => RImplQuran(i.get<DSLocalQuran>()));
    i.addLazySingleton<RReciter>(
      () => RImplReciter(i.get<DSLocalSettings>(), i.get<DSLocalReciters>()),
    );
    i.addLazySingleton<RAudioDownloads>(
      () => RImplAudioDownloads(
        files: i.get<DSLocalAudioFiles>(),
        remote: i.get<DSRemoteAudio>(),
        downloader: i.get<DSAudioDownloader>(),
        reciter: i.get<RReciter>(),
      ),
    );
    i.addLazySingleton<RPlaybackPrefs>(
      () => RImplPlaybackPrefs(i.get<DSLocalPlaybackPrefs>()),
    );
    i.addLazySingleton<CBAudioPlayer>(
      () => CBAudioPlayer(
        quran: i.get<RQuran>(),
        reciters: UCGetReciters(i.get<RReciter>()),
        ensure: UCEnsureAyahDownloaded(i.get<RAudioDownloads>()),
        resolve: UCResolveAyahSource(i.get<RAudioDownloads>()),
        surahStatus: UCGetSurahStatus(i.get<RAudioDownloads>()),
        downloadSurah: UCDownloadSurah(i.get<RAudioDownloads>()),
        getPrefs: UCGetPlaybackPrefs(i.get<RPlaybackPrefs>()),
        savePrefs: UCSavePlaybackPrefs(i.get<RPlaybackPrefs>()),
      ),
    );
    // Reciter list + preview player for the picker screens. App-wide with the
    // player it switches voices on, so it is never rebuilt per visit — each
    // rebuild left the old one registered with AudioFocus, preview player and
    // all.
    i.addLazySingleton<CBReciter>(
      () => CBReciter(
        getReciters: UCGetReciters(i.get<RReciter>()),
        setActive: UCSetActiveReciter(i.get<RReciter>()),
        resolve: UCResolveAyahSource(i.get<RAudioDownloads>()),
        audioPlayer: i.get<CBAudioPlayer>(),
      ),
    );
    i.addSingleton<CBReminders>(
      () => CBReminders(
        box: i.get<BoxReminders>(),
        notifications: i.get<NotificationsService>(),
      ),
    );
    i.addSingleton<CBKhatma>(
      () => CBKhatma(
        planBox: i.get<BoxKhatmaPlan>(),
        dayBox: i.get<BoxKhatmaDay>(),
        completionBox: i.get<BoxKhatmaCompletion>(),
        local: i.get<DSLocalKhatma>(),
        notifications: i.get<NotificationsService>(),
      ),
    );
  }

  @override
  void routes(RouteManager r) {
    r.child(
      RoutesNames.splash,
      transition: TransitionType.fadeIn,
      child: (_) => const SNSplash(),
    );
    r.module(RoutesNames.onboardingBase, module: OnboardingModule());
    r.module(RoutesNames.authBase, module: AuthModule());
    r.module(RoutesNames.homeBase, module: HomeModule());
    r.module(RoutesNames.quranBase, module: QuranModule());
    r.module(RoutesNames.prayerBase, module: PrayerModule());
    r.module(RoutesNames.adhanBase, module: AdhanModule());
    r.module(RoutesNames.radioBase, module: RadioModule());
    r.module(RoutesNames.liveBase, module: LiveModule());
    r.module(RoutesNames.reciteBase, module: ReciteModule());
    r.module(RoutesNames.azkarBase, module: AzkarModule());
    r.module(RoutesNames.tasbihBase, module: TasbihModule());
    r.module(RoutesNames.remindersBase, module: RemindersModule());
    r.module(RoutesNames.mosquesBase, module: MosquesModule());
    r.module(RoutesNames.qiblaBase, module: QiblaModule());
    r.module(RoutesNames.khatmaBase, module: KhatmaModule());
    r.module(RoutesNames.legalBase, module: LegalModule());
    r.module(RoutesNames.settingsBase, module: SettingsModule());
  }
}

/// Modular navigator observer: logs navigation and guards against the
/// empty-stack black screen.
///
/// A screen opened straight from a notification tap has nothing beneath it
/// (the router used `navigate(...)`/`pushNamed(...)` with no Home underneath).
/// Popping the last route empties the router's page stack, and the delegate
/// then paints a blank (black) surface instead of a screen. Whenever a pop or
/// removal leaves the stack empty, fall back to Home.
class AppModularObserver extends NavigatorObserver {
  bool _recoveryScheduled = false;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    debugPrint(
      '[Nav] PUSH ${route.settings.name} (from: ${previousRoute?.settings.name})',
    );
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    debugPrint(
      '[Nav] POP ${route.settings.name} → ${previousRoute?.settings.name}',
    );
    _recoverIfStackEmpty();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _recoverIfStackEmpty();
  }

  /// After the frame settles, if the router stack has no routes left, navigate
  /// to Home. Deferred to a post-frame callback so a stack REPLACEMENT (e.g.
  /// `navigate`, which tears down the old routes before adding the new one) has
  /// finished first — the history is only genuinely empty when nothing remains.
  void _recoverIfStackEmpty() {
    if (_recoveryScheduled) return;
    _recoveryScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _recoveryScheduled = false;
      if (Modular.to.navigateHistory.isEmpty) {
        Modular.to.navigate(RoutesNames.homeBase);
      }
    });
  }
}
