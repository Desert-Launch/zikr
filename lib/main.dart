import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:quran/core/cubits/cb_theme.dart';
import 'package:quran/core/cubits/s_theme.dart';
import 'package:quran/core/data/models/m_app_settings.dart';
import 'package:quran/core/data/sources/local/box_app_settings.dart';
import 'package:quran/core/extension/build_context.dart';
import 'package:quran/core/services/home_widget/home_widget_router.dart';
import 'package:quran/core/services/logging/app_logger.dart';
import 'package:quran/core/services/media/call_interruption.dart';
import 'package:quran/core/services/media/media_artwork.dart';
import 'package:quran/core/services/notifications/in_app_notification_watcher.dart';
import 'package:quran/core/services/notifications/notification_box/m_notification.dart';
import 'package:quran/core/services/notifications/notifications_service.dart';
import 'package:quran/core/services/review/review_prompter.dart';
import 'package:quran/core/services/time/app_timezone.dart';
import 'package:quran/core/services/routes/app_module.dart';
import 'package:quran/core/theme/app_themes.dart';
import 'package:quran/core/utils/helper/orientation_helper.dart';
import 'package:quran/modules/app_update/presentation/cubits/cb_app_update.dart';
import 'package:quran/modules/app_update/presentation/widgets/w_force_update_gate.dart';
import 'package:quran/modules/auth/data/models/m_auth_token.dart';
import 'package:quran/modules/auth/data/models/m_user.dart';
import 'package:quran/modules/auth/presentation/cubits/cb_auth.dart';
import 'package:quran/modules/adhan/data/models/m_adhan_download.dart';
import 'package:quran/modules/adhan/data/models/m_adhan_preference.dart';
import 'package:quran/modules/adhan/data/models/m_adhan_settings.dart';
import 'package:quran/modules/adhan/services/adhan_background.dart';
import 'package:quran/modules/adhan/services/adhan_bootstrap.dart';
import 'package:quran/modules/adhan/services/adhan_scheduler.dart';
import 'package:quran/modules/azkar/data/models/m_azkar_favorite.dart';
import 'package:quran/modules/azkar/data/models/m_azkar_progress.dart';
import 'package:quran/modules/khatma/data/models/m_khatma_completion.dart';
import 'package:quran/modules/khatma/data/models/m_khatma_day.dart';
import 'package:quran/modules/khatma/data/models/m_khatma_plan.dart';
import 'package:quran/modules/khatma/presentation/cubits/cb_khatma.dart';
import 'package:quran/modules/prayer/data/datasources/local/ds_prayer_widget.dart';
import 'package:quran/modules/prayer/data/models/m_prayer_settings.dart';
import 'package:quran/modules/prayer/presentation/cubits/cb_prayer_lock_screen.dart';
import 'package:quran/modules/quran/data/models/m_bookmark.dart';
import 'package:quran/modules/quran/data/models/m_last_read.dart';
import 'package:quran/modules/quran/data/models/m_reciter_pref.dart';
import 'package:quran/modules/quran/data/sources/local/quran_hive_registrar.dart';
import 'package:quran/modules/quran/presentation/cubits/cb_reader_settings.dart';
import 'package:quran/modules/quran/services/basmalah_bootstrap.dart';
import 'package:quran/modules/quran/services/tafsir_bootstrap.dart';
import 'package:quran/modules/radio/presentation/widgets/w_radio_peek_tab.dart';
import 'package:quran/modules/reminders/data/models/m_reminder.dart';
import 'package:quran/modules/reminders/presentation/cubits/cb_reminders.dart';
import 'package:quran/modules/settings/data/models/m_theme_pref.dart';
import 'package:quran/modules/tasbih/data/models/m_tasbih_counter.dart';
import 'package:quran/modules/tasbih/data/models/m_tasbih_history.dart';
import 'package:toastification/toastification.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AppLogger.init();
  AppLogger.info('Boot start', tag: 'main');

  await OrientationHelper.reapply();

  await LocalizeAndTranslate.init(
    supportedLocales: const [Locale('ar'), Locale('en')],
    defaultType: LocalizationDefaultType.asDefined,
    assetLoader: const AssetLoaderRootBundleJson('assets/lang/'),
  );

  // The IANA timezone database, loaded before anything can read a prayer
  // time. `NotificationsService.init()` also needs it, but that runs after the
  // first frame — and prayer times are materialised in their location's zone
  // while the boxes below are still being opened.
  AppTimezone.ensureInitialised();

  await Hive.initFlutter();
  QuranHiveRegistrar.registerAdapters();

  // Open every persisted box before runApp so cubit reads are synchronous.
  await Hive.openBox<MBookmark>('quran_bookmarks');
  await Hive.openBox<MLastRead>('quran_last_read');
  await Hive.openBox<MReciterPref>('quran_reciter_pref');
  await Hive.openBox<String>('quran_reader_settings');
  await Hive.openBox<dynamic>('quran_playback_prefs');
  await Hive.openBox<String>('quran_tafsir');
  await Hive.openBox<MThemePref>('app_theme_pref');
  await Hive.openBox<MAppSettings>('app_settings');
  await Hive.openBox<MUser>('app_user');
  await Hive.openBox<MAuthToken>('app_auth_token');
  await Hive.openBox<MPrayerSettings>('prayer_settings');
  await Hive.openBox<String>('prayer_calendar_cache');
  await Hive.openBox<String>('prayer_methods_cache');
  await Hive.openBox<String>('last_location');
  await Hive.openBox<MAdhanPreference>('adhan_preference');
  await Hive.openBox<MAdhanSettings>('adhan_settings');
  await Hive.openBox<MAdhanDownload>('adhan_downloads');
  await Hive.openBox<MAzkarFavorite>('azkar_favorites');
  await Hive.openBox<String>('azkar_category_favorites');
  await Hive.openBox<MAzkarProgress>('azkar_progress');
  await Hive.openBox<String>('radio_favorites');
  await Hive.openBox<MTasbihCounter>('tasbih_counter');
  await Hive.openBox<MTasbihHistory>('tasbih_history');
  await Hive.openBox<MReminder>('reminders');
  await Hive.openBox<MLocalNotification>('scheduled_notifications');
  await Hive.openBox<MKhatmaPlan>('khatma_plan');
  await Hive.openBox<MKhatmaDay>('khatma_days');
  await Hive.openBox<MKhatmaCompletion>('khatma_completions');

  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.app.quran.audio',
    androidNotificationChannelName: 'Quran Recitation',
    androidNotificationOngoing: true,
  );

  // Home-screen widget: point the plugin at the iOS App Group before the
  // first schedule is resolved — the prayer cubit publishes a snapshot as
  // soon as it hydrates from cache, which is before the post-frame boot
  // steps get a turn. Plugin-global, so the DI instance need not be the one
  // that ran it.
  await DSPrayerWidget().init();

  AppLogger.info('Boot done — runApp', tag: 'main');
  runApp(
    ModularApp(
      module: AppModule(),
      child: const LocalizedApp(child: _Root()),
    ),
  );
}

/// Requests the OS notification permission on app open for returning users who
/// never granted it (completed onboarding on a build that didn't ask, or tapped
/// "Don't Allow"). Notifications back several features — adhan, reminders,
/// azkar, khatma, tasbih — so this is NOT gated on adhan being enabled. New
/// users are handled by the onboarding flow, so it's skipped until onboarding
/// is done to avoid prompting over it. Without the permission,
/// [AdhanScheduler.reschedule] (and the other schedulers) silently no-op.
Future<void> _ensureNotificationPermission() async {
  if (!Modular.get<BoxAppSettings>().current().hasSeenOnboarding) return;
  final notifications = Modular.get<NotificationsService>();
  if (await notifications.hasPermission()) return;
  await notifications.requestPermission();
}

/// Deletes the two prayer boxes this version stopped using.
///
/// `prayer_cache` held one day's times for one location and `prayer_timings_cache`
/// one entry per day; the monthly `prayer_calendar_cache` replaced both. Neither
/// is opened any more — `MPrayerCache`'s adapter is not even registered — so
/// they would sit on disk forever otherwise.
///
/// Deliberately off the critical boot path and never awaited by anything: it is
/// a few kilobytes of tidying, and a failure here must not cost a user their
/// prayer schedule.
Future<void> _dropRetiredPrayerBoxes() async {
  for (final name in const ['prayer_cache', 'prayer_timings_cache']) {
    try {
      await Hive.deleteBoxFromDisk(name);
    } catch (e) {
      AppLogger.warning('Could not drop retired box $name: $e', tag: 'main');
    }
  }
}

/// Runs one boot step, containing its failure.
///
/// The steps below are independent schedulers sharing a single `await` chain,
/// so an exception in any one of them used to abandon every step after it —
/// a plugin error while re-registering reminders would silently cost the user
/// their adhan window, azkar feed, salawat and hourly zekr for that whole
/// session, with nothing in the log to say why.
Future<void> _bootStep(String name, Future<void> Function() run) async {
  try {
    await run();
  } catch (e, st) {
    AppLogger.error(
      'Boot step "$name" failed — continuing with the rest',
      tag: 'main',
      error: e,
      stackTrace: st,
    );
  }
}

/// Wires notification channels + the tap router, then rebuilds every schedule
/// so they survive reboots / timezone changes / an OS cleanup.
Future<void> _bootNotifications() async {
  await _bootStep(
    'notifications.init',
    Modular.get<NotificationsService>().init,
  );
  // Start mirroring scheduled notifications as in-app banners BEFORE the
  // reschedules below, so anything they arm for the next few seconds (an
  // hourly zekr landing on the next :00, say) is already being watched.
  await _bootStep(
    'in-app notification banners',
    () async => Modular.get<InAppNotificationWatcher>().start(),
  );
  // Starts watching for audio-session interruptions (a call, in practice) so
  // the salawat "pause while on a call" setting has something to read. Needs no
  // permission on either platform; a failure here leaves it reading "not
  // interrupted", which is the pre-existing behaviour.
  await _bootStep('call interruption watch', CallInterruption.instance.start);
  // Returning users who finished onboarding on an older build (or declined) may
  // never have granted the notification permission — without it the
  // adhan/reminder/azkar schedulers silently no-op. Re-ask FIRST so the
  // reschedules below actually register (new users are prompted during
  // onboarding, so this is gated on hasSeenOnboarding inside).
  await _bootStep('notification permission', _ensureNotificationPermission);
  // Home-screen widget: route the tap that may have launched us, and keep
  // routing taps while we run.
  await _bootStep('home widget taps', Modular.get<HomeWidgetRouter>().start);
  // Prayer times on the lock screen (Android): load the switch, and re-post
  // the notification a force-stop may have taken down.
  await _bootStep('lock screen prayer', Modular.get<CBPrayerLockScreen>().load);
  // Re-registering every reminder heals a reboot or a force-stop — and is
  // pure churn when neither happened, which on OEMs that kill the process all
  // day is most cold starts. Skipped only when the alarms provably survived.
  await _bootStep('reminders reschedule', () async {
    if (await Modular.get<AdhanScheduler>().alarmsSurvivedAtStart()) return;
    await Modular.get<CBReminders>().rescheduleAll();
  });
  // Fetch the basmalah (Al-Fatiha 1:1) for every reciter once, so the lead-in
  // before ayah 1 of any surah is instant and works offline whichever reciter
  // the user picks. ~1 MB total, skipped entirely once it's on disk. Detached
  // deliberately: nothing below depends on it, and the first launch must not
  // wait on 15 downloads before the adhan window is rebuilt.
  unawaited(
    _bootStep('basmalah prefetch', Modular.get<BasmalahBootstrap>().run),
  );
  // Seed the default tafsir (التفسير الميسّر) once, so the first tap on
  // "tafsir" in the reader shows a commentary instead of an invitation to go
  // download one. Detached for the same reason as the basmalah above, and a
  // no-op on every launch after the first.
  unawaited(
    _bootStep('tafsir seed', Modular.get<TafsirBootstrap>().run),
  );
  unawaited(_bootStep('drop retired prayer boxes', _dropRetiredPrayerBoxes));
  await _bootStep('adhan bootstrap', Modular.get<AdhanBootstrap>().run);
  // Rebuild the rolling adhan window on every cold start so scheduling never
  // depends solely on opening Home or an app-resume event — the resume callback
  // does NOT fire on the initial launch. Cached location only (no premature GPS
  // prompt); Home requests a live fix and reschedules again on success.
  //
  // The rebuild also re-registers the azkar/quran feed, the salawat reminders
  // and the hourly zekr around today's prayer times. When it can't get that far
  // (no cached location yet, adhan off, no permission), they are registered
  // here without prayer times instead — once, not before and after.
  await _bootStep('adhan window', () async {
    final scheduler = Modular.get<AdhanScheduler>();
    if (!await scheduler.reschedule(useCachedLocation: true)) {
      await scheduler.reconcileCompanionNotifications();
    }
  });
  // The khatma wird reminder is armed by CBKhatma itself at module commit —
  // long before this, when the queue still holds the previous session's
  // schedule. On iOS that attempt can be dropped silently against the pending
  // cap, so re-arm it here, once the adhan window has been rebuilt within
  // budget and there is room. A no-op when it's already queued.
  await _bootStep(
    'wird reminder',
    Modular.get<CBKhatma>().ensureReminderScheduled,
  );
  // Arm the weekly Saturday background refresh (Android), and the best-effort
  // iOS background refresh.
  await _bootStep('android background refresh', initAdhanBackground);
  await _bootStep('ios background refresh', initIosBackground);
}

class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> with WidgetsBindingObserver {
  /// Throttle for resume-triggered reschedules (keeps the advance window fresh
  /// without churning the schedule on every app switch).
  ///
  /// Starts at launch, not null: boot rebuilds the window itself, so the first
  /// resume after it — closing the permission dialog is enough — used to
  /// rebuild it again straight away, with a GPS fix on top.
  DateTime _lastResumeReschedule = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Guard every route pop: if the stack empties (e.g. backing out of a screen
    // opened straight from a notification), fall back to Home instead of a
    // blank screen.
    // [appRouteObserver] rides along so a screen holding an orientation
    // override hands it back while it is covered by another screen.
    Modular.setObservers([AppModularObserver(), appRouteObserver]);
    // Load theme + auth state in parallel before the first frame paints.
    Modular.get<CBTheme>().load();
    Modular.get<CBAuth>().bootstrap();
    // Ask the store for a newer build; when one is out, WForceUpdateGate
    // holds the app until it's installed. Independent of the boot chain below.
    unawaited(Modular.get<CBAppUpdate>().check());
    // Materialize the media-notification artwork to a file URI (asset:/// URIs
    // aren't loadable by just_audio_background's artwork downloader).
    MediaArtwork.prepare();
    // Wire notification channels + tap router (silent if not granted yet), then
    // rebuild every schedule so they survive reboots / timezone changes / an OS
    // cleanup, run the one-time adhan bootstrap, and rebuild the adhan window.
    // The store review ask waits for all of it, so the notification permission
    // dialog has been answered before the review prompt can appear.
    _bootNotifications().whenComplete(
      () => _bootStep(
        'review prompt',
        Modular.get<ReviewPrompter>().maybeRequest,
      ),
    );
  }

  @override
  void dispose() {
    Modular.get<InAppNotificationWatcher>().stop();
    unawaited(Modular.get<HomeWidgetRouter>().stop());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The device's light/dark setting changed. The Mushaf reader's page theme
  /// follows it when the user hasn't pinned one, so flipping system dark mode
  /// re-colours an OPEN reader without a restart.
  ///
  /// Handled here rather than in the reader: `CBReaderSettings` is an app-wide
  /// singleton with no BuildContext, and the setting has to stay correct even
  /// when the reader isn't on screen.
  @override
  void didChangePlatformBrightness() {
    // `tryGet`, not `get`. CBReaderSettings lives in QuranModule, and Modular
    // unloads that module the moment the reader's route tree is popped — so
    // flipping system dark mode from anywhere else in the app was asking for a
    // bind that genuinely is not there and taking a BindNotFoundException. This
    // runs on a platform callback rather than in the widget tree, so it
    // surfaced as an unhandled exception rather than as anything the user could
    // see or recover from.
    //
    // Skipping is correct, not merely safe: `CBReaderSettings.load()` resolves
    // the platform brightness itself, so the next time the module is mounted
    // the reader picks up whatever the device settled on.
    Modular.tryGet<CBReaderSettings>()?.applyPlatformBrightness(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // A release can land while the app sits in the background. Self-throttled.
    unawaited(Modular.get<CBAppUpdate>().check());
    // Re-assert the orientation the app wants — portrait, or landscape while
    // the reader or a live broadcast is on screen. The engine can hand the
    // app back without the preference it last set, and a screen disposed
    // while hidden never got to restore it.
    unawaited(OrientationHelper.reapply());
    // Rebuild the advance window on resume so it stays fresh between opens —
    // the reliable path on iOS (and a useful backstop on Android). Throttled.
    final now = DateTime.now();
    if (now.difference(_lastResumeReschedule) < const Duration(hours: 6)) return;
    _lastResumeReschedule = now;
    Modular.get<AdhanScheduler>().reschedule();
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: context.isTablet ? Size(390 * 2, 844) : Size(360, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, _) {
        return BlocBuilder<CBTheme, STheme>(
          bloc: Modular.get<CBTheme>(),
          builder: (_, __) {
            // ToastificationWrapper must sit ABOVE MaterialApp — it walks down
            // for the Navigator's overlay so `AppAlert` can fire without a
            // BuildContext.
            return ToastificationWrapper(
              child: MaterialApp.router(
                title: 'قرآن',
                debugShowCheckedModeBanner: false,
                theme: buildLightTheme(),
                themeMode: ThemeMode.light,
                routerConfig: Modular.routerConfig,
                // Pin the app's Directionality to the language the USER picked,
                // not the device locale. Without this, an Arabic UI on an
                // English-locale phone lays out LTR — mirroring every RTL row
                // (index tabs, search hints, list chevrons).
                locale: LocalizeAndTranslate.getLocale(),
                localizationsDelegates: LocalizeAndTranslate.delegates,
                supportedLocales: LocalizeAndTranslate.getLocals(),
                // Mount the app-wide radio peek tab above every route so it
                // follows the user while a station plays — and the force-update
                // gate above everything, the peek tab included.
                builder: (context, child) => WForceUpdateGate(
                  child: Stack(
                    children: [if (child != null) child, const WRadioPeekTab()],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
