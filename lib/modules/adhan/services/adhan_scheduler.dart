import 'dart:async';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:quran/core/services/logging/app_logger.dart';
import 'package:quran/core/services/notifications/init/init_notifications_service.dart';
import 'package:quran/core/services/notifications/notification_budget.dart';
import 'package:quran/core/services/notifications/notification_channels.dart';
import 'package:quran/core/services/notifications/notification_payload.dart';
import 'package:quran/core/services/notifications/notifications_service.dart';
import 'package:quran/modules/adhan/data/datasources/local/ds_local_adhan.dart';
import 'package:quran/modules/adhan/data/models/m_adhan_settings.dart';
import 'package:quran/modules/adhan/data/sources/local/box_adhan_preference.dart';
import 'package:quran/modules/adhan/data/sources/local/box_adhan_settings.dart';
import 'package:quran/modules/adhan/services/adhan_audio_alarms.dart';
import 'package:quran/modules/adhan/services/adhan_window_diff.dart';
import 'package:quran/modules/prayer/data/datasources/local/ds_last_location.dart';
import 'package:quran/modules/prayer/data/datasources/local/ds_location.dart';
import 'package:quran/modules/prayer/data/models/m_prayer_settings.dart';
import 'package:quran/modules/prayer/data/sources/local/box_prayer_settings.dart';
import 'package:quran/modules/prayer/domain/entities/e_daily_prayer_times.dart';
import 'package:quran/modules/prayer/domain/entities/e_prayer.dart';
import 'package:quran/modules/prayer/domain/entities/e_prayer_schedule.dart';
import 'package:quran/modules/prayer/services/prayer_times_service.dart';
import 'package:quran/modules/prayer/services/prayer_widget_publisher.dart';
import 'package:quran/modules/tasbih/data/datasources/local/ds_hourly_tasbih.dart';
import 'package:quran/modules/tasbih/data/datasources/local/ds_salawat_reminder.dart';

/// Orchestrates prayer-time → adhan-notification scheduling. [reschedule]
/// builds the current week (Saturday–Friday) plus the next week as a buffer,
/// so the schedule survives until the next weekly refresh. Call it on app
/// launch, after a settings change, and after the location/timezone changes.
///
/// Prayer times come from [PrayerTimesService] — the same source the prayer
/// screen renders — so the adhan can never ring on a different calculation
/// from the one the user is looking at. Times are timezone-aware instants, so
/// a DST boundary inside the window needs no special handling here.
///
/// iOS hard-caps pending notifications at 64 across the whole app, so the
/// window is trimmed to [_iosBudget] there; Android has no such cap.
/// Re-running [reschedule] overwrites cleanly because notification ids are
/// deterministic (day-of-year derived).
///
/// **iOS is notification-only.** Android pairs each near-window prayer with a
/// native exact alarm that plays the full adhan from a foreground service; iOS
/// deliberately does not, and never asks for alarm authorization. Every iOS
/// prayer is a plain scheduled notification carrying the bundled `.caf` clip —
/// see [AdhanAudioAlarms] and `ios/Runner/Adhan/AdhanAlarmChannel.swift`.
class AdhanScheduler {
  AdhanScheduler({
    required NotificationsService notifications,
    required DSLocation location,
    required PrayerTimesService times,
    required BoxPrayerSettings prayerSettings,
    required BoxAdhanSettings adhanSettings,
    required BoxAdhanPreference adhanPrefs,
    required DSLocalAdhan local,
    required DSLastLocation lastLocation,
    required AdhanAudioAlarms audioAlarms,
    required InitNotificationsService initNotifications,
    required DSHourlyTasbih hourlyZekr,
    required DSSalawatReminder salawat,
    required PrayerWidgetPublisher widget,
  }) : _notifications = notifications,
       _location = location,
       _times = times,
       _prayerSettings = prayerSettings,
       _adhanSettings = adhanSettings,
       _adhanPrefs = adhanPrefs,
       _local = local,
       _lastLocation = lastLocation,
       _audioAlarms = audioAlarms,
       _initNotifications = initNotifications,
       _hourlyZekr = hourlyZekr,
       _salawat = salawat,
       _widget = widget;

  final NotificationsService _notifications;
  final DSLocation _location;
  final PrayerTimesService _times;
  final BoxPrayerSettings _prayerSettings;
  final BoxAdhanSettings _adhanSettings;
  final BoxAdhanPreference _adhanPrefs;
  final DSLocalAdhan _local;
  final DSLastLocation _lastLocation;
  final AdhanAudioAlarms _audioAlarms;
  final InitNotificationsService _initNotifications;
  final DSHourlyTasbih _hourlyZekr;
  final DSSalawatReminder _salawat;
  final PrayerWidgetPublisher _widget;

  static const int _preWindowDays = 4; // pre-reminders only for the near days

  /// Days of full-adhan native audio alarms armed ahead (Android background
  /// mode). Re-armed on every app open + after reboot, so a small rolling
  /// window is plenty; days beyond it still get the short-clip notification.
  static const int _audioWindowDays = 3;

  /// Adhan's slice of iOS's 64 pending-notification budget. Ignored on Android.
  ///
  /// The split lives in [NotificationBudget] so every feed that permanently
  /// occupies a slot is accounted for in one place. It used to be a flat 40
  /// here, which — with 6 azkar/quran + 5 salawat + 15 hourly zekr — came to
  /// 66 against a cap of 64, so whatever was armed last was silently dropped.
  /// The khatma wird reminder, armed from its cubit rather than the boot chain,
  /// was never queued at all as a result.
  static const int _iosBudget = NotificationBudget.adhanWindow;

  /// Notifications still allowed in the current [reschedule] run (iOS budget).
  int _remaining = 0;

  /// One-shot test notification id. Deliberately outside the main/pre bands so
  /// [_cancelWindow] (and a real reschedule) never clobbers a pending test.
  static const int _testId = 999999;

  // Dedicated id bands so cancelling our window never touches other features.
  static const int _mainBandStart = 200000;
  static const int _mainBandEnd = 300000;
  static const int _preBandStart = 300000;
  static const int _preBandEnd = 400000;

  /// Slot sunrise occupies in `notifyForPrayer` and in a day's id block.
  ///
  /// It follows the five rather than sitting in clock order, so that a settings
  /// record written before sunrise existed keeps every other flag pointing at
  /// the prayer it was set for.
  static const int _sunriseIndex = MPrayerSettings.sunriseIndex;

  /// fajr/dhuhr/asr/maghrib/isha → index used in ids and the per-prayer
  /// notify-toggle list. Sunrise is NOT one of these — it is not a salah and
  /// gets no adhan; it is scheduled separately at [_sunriseIndex].
  static const List<EPrayer> _salah = [
    EPrayer.fajr,
    EPrayer.dhuhr,
    EPrayer.asr,
    EPrayer.maghrib,
    EPrayer.isha,
  ];

  /// The rebuild loop in progress, and the call(s) waiting for the next pass
  /// of it — see [reschedule].
  Future<bool>? _draining;
  _RescheduleArgs? _queuedArgs;

  /// Bumped whenever what a window entry carries changes in a way its inputs
  /// don't show (e.g. new notification details), so every entry re-arms once.
  static const int _planVersion = 1;

  /// Whether this instance has armed the window itself since it was created.
  /// Until it has, the pending list can't be trusted to mean "armed" — see
  /// [AdhanWindowDiff.between] — unless [alarmsSurvivedAtStart] vouches for it.
  bool _windowTrusted = false;

  /// Whether the alarms armed before this process began are known to still be
  /// armed — see [alarmsSurvivedAtStart].
  Future<bool>? _survivedAtStart;

  /// Fingerprint of each native full-adhan alarm known to be armed: those this
  /// process armed, plus — once [alarmsSurvivedAtStart] has vouched for them —
  /// those read back from the native mirror. This is how a rebuild knows an
  /// alarm is already armed exactly as planned.
  final Map<int, String> _armedAudio = {};

  /// Voice channels already created, and voices whose retired channel ids were
  /// already deleted, in this process — see [_resolveChannel].
  final Set<String> _readyChannels = {};
  final Set<String> _retiredVoiceChannels = {};

  /// Whether the old scheduler's today-only ids were cleared in this process.
  bool _legacyIdsCleared = false;

  /// Today's prayer times the companion feeds were last placed around, and
  /// when — lets a rebuild that lands seconds after another (boot, then Home's
  /// live fix) skip placing them again around the very same times.
  String? _companionTimingsKey;
  DateTime? _companionPlacedAt;
  static const Duration _companionFreshFor = Duration(hours: 1);

  /// Debug-only registry of `notification id → resolved fire time`, populated
  /// as the window is (re)built. The OS pending list doesn't expose the fire
  /// time, so this is the only place the concrete date/time is known. Reflects
  /// the most recent [reschedule]/[scheduleTest] in this app session.
  final Map<int, DateTime> _scheduledTimes = {};

  /// Read-only view of the scheduled fire times (see [_scheduledTimes]).
  Map<int, DateTime> get scheduledTimes => Map.unmodifiable(_scheduledTimes);

  /// Whether every alarm armed at the last full re-arm — adhan window, native
  /// adhans, user reminders — is known to have survived until this process
  /// started: no reboot, force-stop, update or permission revoke since, and
  /// recent enough to trust. Android only; false everywhere else.
  ///
  /// Asked once and kept for the process — it describes how the process
  /// started, so the answer can't change while it runs. Boot uses it to skip
  /// re-registering what is provably still registered.
  Future<bool> alarmsSurvivedAtStart() =>
      _survivedAtStart ??= _audioAlarms.alarmsSurvived();

  /// Rebuilds the adhan window from prayer times, touching only what changed.
  /// Safe to call repeatedly. A call that arrives mid-run is not dropped: the
  /// run in progress read its inputs before it, so it is followed by one more
  /// pass (cheap — it diffs against what the first pass just armed), and every
  /// waiting caller completes after that pass.
  ///
  /// [useCachedLocation] skips the live GPS fix and uses the last-known
  /// location instead — required from the weekly background isolate, which
  /// can't acquire a fresh fix. The foreground path persists each fresh fix so
  /// the background path has something to read.
  /// [armAudioAlarms] arms the native full-adhan audio alarms (Android
  /// background auto-play). Only the UI isolate can reach the native channel,
  /// so the weekly background isolate passes `false` and relies on the alarms
  /// the UI isolate / boot receiver already armed.
  /// [force] re-arms every entry even when the pending list says it is already
  /// queued as planned — the explicit "refresh" paths use it to heal a
  /// schedule the OS may have dropped.
  ///
  /// Returns whether the companion feeds (azkar, salawat, hourly zekr) were
  /// placed around today's prayer times by this run — when not, a caller that
  /// needs them armed regardless runs [reconcileCompanionNotifications].
  Future<bool> reschedule({
    bool useCachedLocation = false,
    bool armAudioAlarms = true,
    bool force = false,
  }) {
    final args = _RescheduleArgs(
      useCachedLocation: useCachedLocation,
      armAudioAlarms: armAudioAlarms,
      force: force,
    );
    final queued = _queuedArgs;
    _queuedArgs = queued == null ? args : queued.merge(args);
    return _draining ??= _drain();
  }

  /// Runs passes until no call is waiting. Cleared in `finally`, before its
  /// future completes, so a call can never latch onto a finished loop.
  Future<bool> _drain() async {
    var placedCompanions = false;
    try {
      while (true) {
        final args = _queuedArgs;
        if (args == null) break;
        _queuedArgs = null;
        placedCompanions = await _reschedule(
          useCachedLocation: args.useCachedLocation,
          armAudioAlarms: args.armAudioAlarms,
          force: args.force,
        );
      }
    } finally {
      _draining = null;
    }
    return placedCompanions;
  }

  Future<bool> _reschedule({
    required bool useCachedLocation,
    required bool armAudioAlarms,
    required bool force,
  }) async {
    final settings = _adhanSettings.current();
    if (!settings.enabled) {
      await _clearWindow(armAudioAlarms: armAudioAlarms);
      // The sweep above spared a pending test; nothing may ring once the
      // master switch is off, so drop it here instead.
      await _notifications.cancel(_testId);
      if (armAudioAlarms) await _audioAlarms.cancel(_testId);
      _scheduledTimes.remove(_testId);
      AppLogger.info('Adhan disabled — window cleared', tag: 'AdhanScheduler');
      await _mirrorWidgetFromCache();
      return false;
    }

    if (!await _notifications.hasPermission()) {
      await _clearWindow(armAudioAlarms: armAudioAlarms);
      AppLogger.warning(
        'No notification permission — adhan scheduling skipped (0 queued)',
        tag: 'AdhanScheduler',
      );
      await _mirrorWidgetFromCache();
      return false;
    }

    LocationResult? loc;
    if (useCachedLocation) {
      loc = _lastLocation.read();
    } else {
      try {
        loc = await _location.currentPosition();
        if (loc != null) await _lastLocation.write(loc);
      } catch (e) {
        AppLogger.warning(
          'Adhan scheduling: live location failed ($e) — using cached',
          tag: 'AdhanScheduler',
        );
        loc = _lastLocation.read();
      }
    }
    if (loc == null) {
      await _clearWindow(armAudioAlarms: armAudioAlarms);
      AppLogger.warning(
        'Adhan scheduling: no location available — skipped (0 queued)',
        tag: 'AdhanScheduler',
      );
      return false;
    }

    final prayer = _prayerSettings.current();
    final notify = prayer.notifyForPrayer;
    final pref = _adhanPrefs.current();

    // One resolve for the whole window, through the same service the prayer
    // screen uses — so what rings and what is displayed are the same numbers,
    // calculated by the same authority, in the same timezone. It normally
    // costs no network: the months are cached.
    EPrayerSchedule? schedule;
    (await _times.scheduleFor(loc)).fold(
      (failure) => AppLogger.warning(
        'Adhan scheduling: prayer times unavailable (${failure.message}) '
        '— skipped (0 queued)',
        tag: 'AdhanScheduler',
      ),
      (value) => schedule = value,
    );
    final resolved = schedule;
    if (resolved == null || resolved.isEmpty) {
      await _clearWindow(armAudioAlarms: armAudioAlarms);
      return false;
    }

    // The widget reads the same resolution, on every path this runs from —
    // boot, resume, and the headless weekly refresh — which is what keeps
    // it valid on a phone whose owner never opens the app.
    unawaited(_widget.publish(resolved));

    // Android background full-adhan: when on, the near-window prayers get a
    // SILENT notification + a native alarm that plays the full adhan via the
    // foreground service. Days beyond the audio window (and all non-Android /
    // mode-off cases) fall back to the short-clip notification. iOS always
    // uses the short .caf (Apple's 30s cap) — no native audio is possible.
    final fullAndroid =
        Platform.isAndroid &&
        settings.androidBackgroundFullAdhan &&
        settings.playbackMode == MAdhanSettings.playbackFull;

    // Effective Fajr voice (a per-prayer override still wins per day below).
    String? fajrVoiceId;
    if (pref.useFajrSpecific) {
      final explicit = pref.fajrAdhanId;
      fajrVoiceId = (explicit != null && explicit.isNotEmpty)
          ? explicit
          : (await _local.fajrDefault()).id;
    }

    // Voices that ship a separate Fajr recording. Whichever voice Fajr ends
    // up on, if it's in this set the sound name picks up a `_fajr` suffix and
    // resolves to the Fajr take instead of the daytime one. Voices outside it
    // (remote/downloaded ones) keep their single recording, so a missing
    // variant can never leave Fajr silent.
    final fajrVariants = {
      for (final adhan in await _local.all())
        if (adhan.hasFajrVariant) adhan.id,
    };

    // Window: today → end of next week (weeks run Saturday–Friday), trimmed
    // to the iOS budget; Android schedules the whole window. Pure integer
    // day-counting keeps the horizon DST-safe.
    //
    // "Today" is taken in the LOCATION's timezone, not the device's: a
    // traveller whose phone hasn't caught up must still have the window
    // start on the right day.
    final now = DateTime.now();
    final startDay = resolved.localDay(now);
    final daysIntoWeek =
        (startDay.weekday - DateTime.saturday) % 7; // 0 = Saturday
    final totalDays = 14 - daysIntoWeek; // 8..14
    _remaining = Platform.isIOS ? _iosBudget : 1 << 30;

    // Today's prayer times, captured for the companion-notification
    // reconciliation (azkar re-timing + hourly-zekr conflict avoidance).
    EDailyPrayerTimes? todayTimings;

    final plan = <_PlannedAlert>[];
    for (var dayOffset = 0; dayOffset < totalDays; dayOffset++) {
      if (_remaining <= 0) break;
      final date = DateTime(
        startDay.year,
        startDay.month,
        startDay.day + dayOffset,
      );
      final timings = resolved.dayFor(date);
      if (timings == null) continue; // no data for this day, keep going
      if (dayOffset == 0) todayTimings = timings;

      await _planDay(
        plan: plan,
        date: date,
        timings: timings,
        notify: notify,
        vibrate: settings.vibrate,
        volume: settings.adhanVolume,
        duaAfter: settings.duaAfterAdhan,
        voiceIdPerPrayer: prayer.adhanIdPerPrayer ?? const {},
        preNotifyPerPrayer: prayer.preNotifyMinutesPerPrayer ?? const {},
        defaultVoiceId: pref.defaultAdhanId,
        fajrVoiceId: fajrVoiceId,
        fajrVariants: fajrVariants,
        fullAndroid: fullAndroid,
        fullScreen: settings.fullScreenAlarm,
        dayOffset: dayOffset,
        scheduledPre: dayOffset < _preWindowDays,
        now: now,
      );
    }

    await _applyPlan(plan, armAudioAlarms: armAudioAlarms, force: force);

    // Re-time the azkar to today's prayer times and reschedule the hourly
    // zekr around the now-known prayer/azkar slots. UI-isolate only — the
    // weekly background isolate (armAudioAlarms=false) may not have the
    // companion Hive boxes open, and the UI isolate redoes this on next open.
    if (!armAudioAlarms || todayTimings == null) return false;
    await _placeCompanionsAround(todayTimings);
    return true;
  }

  /// Makes the queued window match [plan], doing only the work that differs.
  ///
  /// Entries already queued exactly as planned are left alone, everything else
  /// is (re)scheduled in place — the same id replaces, so nothing is cancelled
  /// first — and only ids the plan no longer holds are cancelled. The first
  /// pass of a process (and a [force]d one) re-arms every entry anyway, since
  /// only then can a force-stop's lost alarms be told apart from armed ones —
  /// unless [alarmsSurvivedAtStart] says nothing was lost, which on the OEMs
  /// that kill the process all day is most cold starts.
  Future<void> _applyPlan(
    List<_PlannedAlert> plan, {
    required bool armAudioAlarms,
    required bool force,
  }) async {
    var trusted = _windowTrusted && !force;
    // UI isolate only: the survival check and the read-back both go through
    // the native channel the background isolate can't reach. Asked even on a
    // forced pass, which ignores the answer: this pass is about to mark the
    // alarms armed, and the answer has to be settled before that, or boot
    // would read this process's own mark as the previous one surviving.
    if (!trusted && armAudioAlarms) {
      final survived = await alarmsSurvivedAtStart();
      if (survived && !force) {
        _armedAudio
          ..clear()
          ..addAll(await _audioAlarms.armedFingerprints());
        trusted = true;
      }
    }
    if (!trusted) {
      // Native alarms have no read-back to diff against, so an untrusted pass
      // re-arms them from scratch. [_testId] is spared for the same reason
      // [_cancelWindow] skips it: the test alarm is not part of the window and
      // is never re-armed here, so clearing it would just delete it. Rebuilds
      // run on every prayer refresh, so that reliably killed any test armed
      // moments earlier — taking the audio, the playback service and the
      // full-screen alarm with it.
      if (armAudioAlarms) {
        await _audioAlarms.cancelAll(except: const {_testId});
        _armedAudio.clear();
      }
      await _clearLegacyIds();
    }

    final queued = <int, String?>{};
    for (final request in await _notifications.pending()) {
      if (_inWindow(request.id)) {
        queued[request.id] = _fingerprintOf(request.payload);
      }
    }
    final diff = AdhanWindowDiff.between(
      planned: {for (final alert in plan) alert.id: alert.fingerprint},
      queued: queued,
      trustQueued: trusted,
    );

    // Stale entries go first: on iOS a new id added while the queue is at its
    // 64-request cap is dropped silently, and these free their slots.
    for (final id in diff.toCancel) {
      await _notifications.cancel(id);
    }

    var armed = 0;
    for (final alert in plan) {
      final audioStale =
          armAudioAlarms &&
          alert.audio != null &&
          _armedAudio[alert.id] != alert.fingerprint;
      if (diff.toSchedule.contains(alert.id) || audioStale) {
        await _arm(alert, armAudioAlarms: armAudioAlarms);
        armed++;
      }
    }

    // Native alarms this process armed for entries that no longer carry one —
    // the prayer was switched off, or full-adhan mode was turned off.
    if (armAudioAlarms) {
      final plannedAudio = {
        for (final alert in plan)
          if (alert.audio != null) alert.id,
      };
      final orphans = _armedAudio.keys
          .where((id) => !plannedAudio.contains(id))
          .toList();
      for (final id in orphans) {
        await _audioAlarms.cancel(id);
        _armedAudio.remove(id);
      }
    }

    _scheduledTimes.removeWhere((id, _) => _inWindow(id));
    for (final alert in plan) {
      _scheduledTimes[alert.id] = alert.when;
    }
    _windowTrusted = true;
    // Everything planned was just armed from scratch — the point the next
    // process's [alarmsSurvivedAtStart] measures from.
    if (!trusted && armAudioAlarms) await _audioAlarms.markAlarmsArmed();

    // Diagnostic: surface how many adhan notifications are actually queued
    // after a rebuild. A 0 here (with permission + location present) points
    // at prayer-time fetches failing; a healthy run shows tens of pending.
    final pending = await _notifications.pending();
    final adhanPending = pending.where((r) => _inWindow(r.id)).length;
    AppLogger.info(
      'Adhan window ${trusted ? 'updated' : 'rebuilt'} — $armed armed, '
      '${plan.length - armed} already queued, ${diff.toCancel.length} '
      'cancelled; $adhanPending adhan notifications pending '
      '(app total: ${pending.length})',
      tag: 'AdhanScheduler',
    );
  }

  /// Schedules [alert]'s notification and, when it plays the full adhan
  /// natively, its alarm — replacing whatever was queued under the same id.
  Future<void> _arm(_PlannedAlert alert, {required bool armAudioAlarms}) async {
    await _notifications.scheduleAt(
      id: alert.id,
      when: alert.when,
      title: alert.title,
      body: alert.body,
      channel: alert.channel,
      iosSound: alert.iosSound,
      alarm: alert.alarm,
      payload: alert.stampedPayload,
    );

    final audio = alert.audio;
    if (audio == null || !armAudioAlarms) return;
    final armed = await _audioAlarms.schedule(
      id: alert.id,
      when: alert.when,
      rawRes: audio.rawRes,
      title: audio.title,
      body: audio.body,
      stopLabel: audio.stopLabel,
      openLabel: audio.openLabel,
      prayerKey: audio.prayerKey,
      fullScreen: audio.fullScreen,
      volume: audio.volume,
      vibrate: audio.vibrate,
      duaAfter: audio.duaAfter,
      fingerprint: alert.fingerprint,
    );
    if (armed) {
      _armedAudio[alert.id] = alert.fingerprint;
    } else {
      _armedAudio.remove(alert.id);
    }
  }

  /// Places the companion feeds around [timings] unless this process did so
  /// for the very same times within [_companionFreshFor]. Cold start runs the
  /// window twice in quick succession (boot on the cached location, then Home
  /// on the live fix) — the second placement would only redo the first.
  Future<void> _placeCompanionsAround(EDailyPrayerTimes timings) async {
    final placedAt = _companionPlacedAt;
    if (_companionTimingsKey == _timingsKey(timings) &&
        placedAt != null &&
        DateTime.now().difference(placedAt) < _companionFreshFor) {
      return;
    }
    await reconcileCompanionNotifications(timings: timings);
  }

  String _timingsKey(EDailyPrayerTimes t) => [
    t.fajr,
    t.dhuhr,
    t.asr,
    t.maghrib,
    t.isha,
  ].map((time) => time.millisecondsSinceEpoch).join(',');

  /// Cancels the whole window — notifications and, when this isolate owns
  /// them, the native alarms — for the paths that end with nothing queued.
  Future<void> _clearWindow({required bool armAudioAlarms}) async {
    await _cancelWindow();
    if (armAudioAlarms) {
      await _audioAlarms.cancelAll(except: const {_testId});
      _armedAudio.clear();
    }
    _windowTrusted = false;
  }

  bool _inWindow(int id) =>
      (id >= _mainBandStart && id < _mainBandEnd) ||
      (id >= _preBandStart && id < _preBandEnd);

  /// The fingerprint a queued window entry was armed with, read back from its
  /// payload — `null` for entries armed before fingerprints existed.
  String? _fingerprintOf(String? payload) {
    if (payload == null) return null;
    return NotificationPayload.fromJson(
      payload,
    ).data[AdhanWindowDiff.payloadKey]?.toString();
  }

  /// Feeds the home-screen widget on the paths that bail out of [reschedule]
  /// before a schedule is resolved — adhan off, or no notification permission.
  ///
  /// The widget depends on neither, so it is mirrored from the last known
  /// location and the cached months: no GPS prompt, no network. When nothing
  /// is cached yet the widget keeps whatever it last showed; the prayer
  /// screen's own refresh publishes as soon as times exist.
  Future<void> _mirrorWidgetFromCache() async {
    final loc = _lastLocation.read();
    if (loc == null) return;
    (await _times.scheduleFor(loc, cacheOnly: true)).fold(
      (_) {},
      (schedule) => unawaited(_widget.publish(schedule)),
    );
  }

  /// Places every non-adhan feed in one deterministic priority order, so no two
  /// notifications land within 10 minutes of each other:
  ///
  ///   1. **prayer times** — fixed, never moved;
  ///   2. **azkar / quran feed** — morning azkar → Fajr+1h, evening azkar →
  ///      Maghrib−15m (the rest keep their JSON times);
  ///   3. **salawat reminders** — nudged off `:30` only where 1–2 collide;
  ///   4. **hourly zekr** — nudged off `:00` only where 1–3 collide.
  ///
  /// Each step feeds the times it claimed into the next step's reserved set.
  /// Pass [timings] when live prayer times are known; without them (boot, before
  /// a location fix) steps 2–4 still run so the feeds are scheduled — the next
  /// call with timings refines their minutes.
  ///
  /// Failures here never break the adhan schedule (best-effort companion work).
  Future<void> reconcileCompanionNotifications({
    EDailyPrayerTimes? timings,
  }) async {
    // Whatever happens below, the feeds are no longer known to sit around the
    // last recorded times; only a completed placement with timings says so.
    _companionTimingsKey = null;
    _companionPlacedAt = null;
    try {
      final prayers = <DateTime>[
        if (timings != null) ...[
          timings.fajr,
          timings.dhuhr,
          timings.asr,
          timings.maghrib,
          timings.isha,
        ],
      ];

      // Re-registers the azkar/quran feed every launch — ids are stable, so
      // this overwrites in place and heals a schedule the OS dropped.
      final initTimes = await _initNotifications.reconcile(
        reservedTimes: prayers,
        fajrTime: timings?.fajr,
        maghribTime: timings?.maghrib,
      );

      final reserved = [...prayers, ...initTimes];
      final salawatTimes = await _salawat.rescheduleFromSettings(
        reservedTimes: reserved,
      );
      await _hourlyZekr.rescheduleWithReservedTimes([
        ...reserved,
        ...salawatTimes,
      ]);
      if (timings != null) {
        _companionTimingsKey = _timingsKey(timings);
        _companionPlacedAt = DateTime.now();
      }
    } catch (e, st) {
      AppLogger.error(
        'Companion notification reconciliation failed',
        tag: 'AdhanScheduler',
        error: e,
        stackTrace: st,
      );
    }
  }

  /// Cancels every adhan notification AND native alarm so a disabled master
  /// switch leaves nothing pending.
  Future<void> cancelAll() async {
    await _cancelWindow();
    await _notifications.cancel(_testId);
    // The native audio alarms are a schedule of their own — cancelling the
    // notifications does not touch them. Without this, switching adhan off
    // silenced the tray while the full adhan still played, and the full-screen
    // alarm still took over the phone, at the next prayer. No exception list
    // here: off means nothing rings, the test alarm included.
    await _audioAlarms.cancelAll();
    _armedAudio.clear();
    _windowTrusted = false;
    _scheduledTimes.remove(_testId);
  }

  /// Schedules a single test adhan [after] from now (default 1 minute),
  /// routed through the EXACT same channel/sound/alarm path a real prayer
  /// uses. This isolates the notification pipeline (permission, exact-alarm
  /// delivery, timezone, the selected voice's sound) from the location /
  /// prayer-time fetch chain — if the test fires but real adhans don't, the
  /// problem is location or prayer-time fetching, not notifications.
  ///
  /// Returns the fire time, or null if notification permission isn't granted
  /// (the caller should prompt). Uses the default voice and a dedicated
  /// [_testId] outside the scheduling bands, so it never disturbs the real
  /// window and a real reschedule never cancels it.
  Future<DateTime?> scheduleTest({
    Duration after = const Duration(minutes: 1),
    EPrayer prayer = EPrayer.dhuhr,
  }) async {
    if (!await _notifications.hasPermission()) {
      AppLogger.warning(
        'Test adhan skipped — no notification permission',
        tag: 'AdhanScheduler',
      );
      return null;
    }

    final settings = _adhanSettings.current();
    final pref = _adhanPrefs.current();

    // A Fajr test has to resolve its voice the way the real window does —
    // per-prayer override → Fajr-specific voice → default — or it would prove
    // nothing about the prayer it claims to be testing. Every other prayer
    // keeps the plain default-voice behaviour this button has always had.
    String? voiceId = pref.defaultAdhanId;
    if (prayer == EPrayer.fajr) {
      String? fajrVoiceId;
      if (pref.useFajrSpecific) {
        final explicit = pref.fajrAdhanId;
        fajrVoiceId = (explicit != null && explicit.isNotEmpty)
            ? explicit
            : (await _local.fajrDefault()).id;
      }
      voiceId = _voiceForPrayer(
        prayer,
        _prayerSettings.current().adhanIdPerPrayer ?? const {},
        pref.defaultAdhanId,
        fajrVoiceId,
      );
    }

    // …and then through the same `_fajr` recording swap, so the test plays the
    // exact file Fajr will play.
    final fajrVariants = {
      for (final adhan in await _local.all())
        if (adhan.hasFajrVariant) adhan.id,
    };
    final soundId = _soundForPrayer(voiceId, prayer, fajrVariants);

    final fullAndroid =
        Platform.isAndroid &&
        settings.androidBackgroundFullAdhan &&
        settings.playbackMode == MAdhanSettings.playbackFull;
    final useFullAdhan = fullAndroid && soundId != null && soundId.isNotEmpty;

    final when = DateTime.now().add(after);

    final channel = useFullAdhan
        ? _silentChannel(vibrate: settings.vibrate)
        : await _resolveChannel(soundId, vibrate: settings.vibrate);
    final iosSound = _iosClipFor(soundId);

    await _notifications.scheduleAt(
      id: _testId,
      when: when,
      title: 'adhan_test_notif_title'.tr(),
      body: 'adhan_test_notif_body'.tr(),
      channel: channel,
      iosSound: iosSound,
      alarm: !useFullAdhan,
      payload: NotificationPayload(type: 'adhan', data: {'prayer': prayer.key}),
    );

    if (useFullAdhan) {
      await _audioAlarms.schedule(
        id: _testId,
        when: when,
        rawRes: '${soundId}_full',
        title: 'adhan_playing_title'.tr(),
        body: 'adhan_test_notif_title'.tr(),
        stopLabel: 'adhan_stop'.tr(),
        openLabel: 'adhan_alarm_open'.tr(),
        prayerKey: prayer.key,
        fullScreen: settings.fullScreenAlarm,
        volume: settings.adhanVolume,
        vibrate: settings.vibrate,
        duaAfter: settings.duaAfterAdhan,
      );
    }
    _scheduledTimes[_testId] = when;

    AppLogger.info(
      'Test adhan scheduled at $when (voice: ${voiceId ?? 'default'}, '
      'androidFull: $useFullAdhan)',
      tag: 'AdhanScheduler',
    );
    return when;
  }

  /// Appends [date]'s adhan, pre-adhan and sunrise entries to [plan]. Plans
  /// only — nothing is scheduled until [_applyPlan] diffs the whole window.
  Future<void> _planDay({
    required List<_PlannedAlert> plan,
    required DateTime date,
    required EDailyPrayerTimes timings,
    required List<bool> notify,
    // The only `MAdhanSettings` fields this needs; passing the whole (untyped)
    // record here was how a dead parameter survived a refactor unnoticed.
    required bool vibrate,
    required int volume,
    required bool duaAfter,
    required Map<String, String> voiceIdPerPrayer,
    required Map<String, int> preNotifyPerPrayer,
    required String? defaultVoiceId,
    required String? fajrVoiceId,
    required Set<String> fajrVariants,
    required bool fullAndroid,
    required bool fullScreen,
    required int dayOffset,
    required bool scheduledPre,
    required DateTime now,
  }) async {
    final doy = _dayOfYear(date);
    for (var i = 0; i < _salah.length; i++) {
      if (_remaining <= 0) return;
      if (i >= notify.length || !notify[i]) continue;
      final prayer = _salah[i];
      final time = timings.timeFor(prayer);
      if (time.isBefore(now)) continue;
      final voiceId = _voiceForPrayer(
        prayer,
        voiceIdPerPrayer,
        defaultVoiceId,
        fajrVoiceId,
      );
      // Every sound name below derives from this, not from `voiceId`: at Fajr a
      // voice with a Fajr take resolves to that recording instead.
      final soundId = _soundForPrayer(voiceId, prayer, fajrVariants);

      // Full-adhan native playback applies to near-window prayers with a known
      // voice. The notification then goes silent (the foreground service plays
      // the audio); the silencing is independent of whether we can arm the
      // alarm here, so the weekly background isolate doesn't re-sound prayers
      // the UI isolate already armed natively.
      final useFullAdhan =
          fullAndroid &&
          soundId != null &&
          soundId.isNotEmpty &&
          dayOffset < _audioWindowDays;

      final id = _mainBandStart + doy * 10 + i;
      final prayerName = 'prayer_${prayer.key}'.tr();
      final title = 'adhan_notif_title'.tr().replaceFirst(
        '{{prayer}}',
        prayerName,
      );

      plan.add(
        _PlannedAlert(
          id: id,
          when: time,
          title: title,
          body: 'adhan_notif_body'.tr(),
          channel: useFullAdhan
              ? _silentChannel(vibrate: vibrate)
              : await _resolveChannel(soundId, vibrate: vibrate),
          iosSound: _iosClipFor(soundId),
          // A silent full-adhan companion shouldn't raise a full-screen alarm
          // intent; the service's own notification carries the Stop control.
          alarm: !useFullAdhan,
          payload: NotificationPayload(
            type: 'adhan',
            data: {'prayer': prayer.key},
          ),
          audio: useFullAdhan
              ? _PlannedAudio(
                  rawRes: '${soundId}_full',
                  title: 'adhan_playing_title'.tr(),
                  body: title,
                  stopLabel: 'adhan_stop'.tr(),
                  openLabel: 'adhan_alarm_open'.tr(),
                  prayerKey: prayer.key,
                  fullScreen: fullScreen,
                  volume: volume,
                  vibrate: vibrate,
                  duaAfter: duaAfter,
                )
              : null,
        ),
      );
      _remaining--;

      final preMinutes = preNotifyPerPrayer[prayer.key] ?? 0;
      if (scheduledPre && preMinutes > 0 && _remaining > 0) {
        final preTime = time.subtract(Duration(minutes: preMinutes));
        if (preTime.isAfter(now)) {
          plan.add(
            _PlannedAlert(
              id: _preBandStart + doy * 10 + i,
              when: preTime,
              title: 'adhan_notif_pre_title'.tr().replaceFirst(
                '{{prayer}}',
                prayerName,
              ),
              body: 'adhan_notif_pre_body'.tr().replaceFirst(
                '{{m}}',
                '$preMinutes',
              ),
              channel: AppNotificationChannels.adhanPre,
              payload: NotificationPayload(
                type: 'prayer',
                data: {'prayer': prayer.key},
              ),
            ),
          );
          _remaining--;
        }
      }
    }

    _planSunrise(
      plan: plan,
      doy: doy,
      timings: timings,
      notify: notify,
      now: now,
    );
  }

  /// The sunrise marker.
  ///
  /// Deliberately NOT part of the salah loop above, and deliberately not an
  /// adhan. Shurooq is not a prayer — there is no call to it — so this is a
  /// plain notification on the ordinary prayer channel saying the Fajr window
  /// has closed: no voice, no per-prayer voice override, no alarm intent, no
  /// pre-notification, no full-adhan path.
  ///
  /// It rides in the same id block as the day's five (`doy * 10 + 5`), which
  /// leaves it inside the main band — so [_cancelWindow] tears it down with
  /// everything else and it needs no band or budget reservation of its own. It
  /// draws from the same [_remaining] as the prayers, so an iOS queue that is
  /// nearly full drops the tail of the horizon rather than overflowing.
  void _planSunrise({
    required List<_PlannedAlert> plan,
    required int doy,
    required EDailyPrayerTimes timings,
    required List<bool> notify,
    required DateTime now,
  }) {
    if (_remaining <= 0) return;
    // A record written before sunrise existed is five long — absent reads off.
    if (_sunriseIndex >= notify.length || !notify[_sunriseIndex]) return;

    final time = timings.timeFor(EPrayer.sunrise);
    if (time.isBefore(now)) return;

    plan.add(
      _PlannedAlert(
        id: _mainBandStart + doy * 10 + _sunriseIndex,
        when: time,
        title: 'adhan_sunrise_title'.tr(),
        body: 'adhan_sunrise_body'.tr(),
        channel: AppNotificationChannels.prayer,
        payload: const NotificationPayload(
          type: 'prayer',
          data: {'prayer': 'sunrise'},
        ),
      ),
    );
    _remaining--;
  }

  /// Per-prayer voice: an explicit per-prayer override wins; otherwise Fajr
  /// uses the Fajr-specific voice (when enabled) and every other prayer falls
  /// back to the default. Mirrors `CBAdhanPlayer.adhanForPrayer` so the
  /// notification sound matches the in-app playback.
  String? _voiceForPrayer(
    EPrayer prayer,
    Map<String, String> perPrayer,
    String? defaultVoiceId,
    String? fajrVoiceId,
  ) {
    final override = perPrayer[prayer.key];
    if (override != null && override.isNotEmpty) return override;
    if (prayer == EPrayer.fajr && fajrVoiceId != null) return fajrVoiceId;
    return defaultVoiceId;
  }

  /// The sound name to ask each platform for — a *recording*, where
  /// [_voiceForPrayer] picks a *voice*.
  ///
  /// The Fajr adhan is not the daytime adhan: it adds
  /// «الصلاة خير من النوم». So at Fajr a voice that ships a Fajr take resolves
  /// to `<voiceId>_fajr`, which is the stem every platform name is built from
  /// (`res/raw/<stem>` for the channel clip, `res/raw/<stem>_full` for native
  /// playback, `<stem>.caf` on iOS).
  ///
  /// [fajrVariants] is the guard: a voice without a Fajr take — a downloaded or
  /// catalog-only one — keeps its single recording rather than pointing at a
  /// file that isn't bundled.
  String? _soundForPrayer(
    String? voiceId,
    EPrayer prayer,
    Set<String> fajrVariants,
  ) {
    if (voiceId == null || voiceId.isEmpty) return voiceId;
    if (prayer != EPrayer.fajr || !fajrVariants.contains(voiceId)) {
      return voiceId;
    }
    return '${voiceId}_fajr';
  }

  Future<void> _cancelWindow() async {
    final pending = await _notifications.pending();
    for (final r in pending) {
      if (_inWindow(r.id)) await _notifications.cancel(r.id);
    }
    // Drop stale window entries from the debug registry (the test id lives
    // outside these bands, so it survives).
    _scheduledTimes.removeWhere((id, _) => _inWindow(id));
    await _clearLegacyIds();
  }

  /// Clears the legacy today-only ids (1000–1004) from the old scheduler —
  /// once per process: every cancel rewrites the plugin's whole stored
  /// schedule, and these never come back once gone.
  Future<void> _clearLegacyIds() async {
    if (_legacyIdsCleared) return;
    for (var id = 1000; id <= 1004; id++) {
      await _notifications.cancel(id);
    }
    _legacyIdsCleared = true;
  }

  int _dayOfYear(DateTime d) => d.difference(DateTime(d.year)).inDays + 1;

  /// Resolves the Android channel for [voiceId]'s SHORT notification clip
  /// (`res/raw/<voiceId>`, the 28s alert). The full adhan is never a channel
  /// sound — Android truncates long channel sounds, so multi-minute playback is
  /// handled by the native foreground service instead. If the raw resource is
  /// missing, Android falls back to the default sound — no crash. Null voice →
  /// shared channel.
  ///
  /// [vibrate] picks between a voice's two channels rather than setting a flag:
  /// Android freezes vibration at channel creation, so each voice gets a
  /// non-vibrating id and a `_vib` twin, both created on demand and both kept
  /// so flipping the setting back is instant.
  Future<AndroidNotificationChannel> _resolveChannel(
    String? voiceId, {
    required bool vibrate,
  }) async {
    if (voiceId == null || voiceId.isEmpty) {
      return vibrate
          ? AppNotificationChannels.adhanVibrate
          : AppNotificationChannels.adhan;
    }
    // Suffix history, each step forced by a setting Android freezes at channel
    // creation: `adhan_<voiceId>` (notification audio attributes) → `_alarm`
    // (moved onto the alarm volume) → `_alarm2` (stopped vibrating). Those two
    // old ids are dead and deleted, so they don't linger in the app's
    // notification settings as duplicates. `_alarm2` and `_alarm2_vib` are the
    // live pair — never delete either, the toggle switches between them.
    final channelId = vibrate
        ? 'adhan_${voiceId}_alarm2_vib'
        : 'adhan_${voiceId}_alarm2';
    // Each call is a binder round trip, and a window resolves the same one or
    // two voices for every prayer in it — so both steps run once per voice per
    // process rather than once per notification.
    if (_retiredVoiceChannels.add(voiceId)) {
      await _notifications.deleteChannel('adhan_$voiceId');
      await _notifications.deleteChannel('adhan_${voiceId}_alarm');
    }
    if (_readyChannels.add(channelId)) {
      await _notifications.createVoiceChannel(
        id: channelId,
        name: vibrate ? 'Adhan (vibrate)' : 'Adhan',
        rawResource: voiceId,
        enableVibration: vibrate,
      );
    }
    return AndroidNotificationChannel(
      channelId,
      vibrate ? 'Adhan (vibrate)' : 'Adhan',
      importance: Importance.max,
      playSound: true,
      enableVibration: vibrate,
    );
  }

  /// The soundless companion shown while the native service plays the full
  /// adhan — vibrating twin when the user asked for a buzz.
  AndroidNotificationChannel _silentChannel({required bool vibrate}) => vibrate
      ? AppNotificationChannels.adhanSilentVibrate
      : AppNotificationChannels.adhanSilent;

  /// iOS per-notification sound: `<voiceId>.caf` (must be a ≤28s clip bundled
  /// in the Runner). iOS falls back to the default sound when the file isn't
  /// in the bundle, so returning the name unconditionally is safe.
  String? _iosClipFor(String? voiceId) =>
      (voiceId == null || voiceId.isEmpty) ? null : '$voiceId.caf';
}

/// One window entry exactly as it would be handed to the OS — everything that
/// decides how and when it rings, so [fingerprint] changes whenever any of it
/// does.
class _PlannedAlert {
  _PlannedAlert({
    required this.id,
    required this.when,
    required this.title,
    required this.body,
    required this.channel,
    required this.payload,
    this.iosSound,
    this.alarm = false,
    this.audio,
  });

  final int id;
  final DateTime when;
  final String title;
  final String body;
  final AndroidNotificationChannel channel;
  final NotificationPayload payload;
  final String? iosSound;
  final bool alarm;

  /// The native full-adhan alarm paired with this entry, when it plays one.
  final _PlannedAudio? audio;

  late final String fingerprint = AdhanWindowDiff.fingerprint([
    AdhanScheduler._planVersion,
    id,
    when.millisecondsSinceEpoch,
    title,
    body,
    channel.id,
    iosSound,
    alarm,
    payload.type,
    ...(payload.data.entries.map((e) => '${e.key}=${e.value}').toList()
      ..sort()),
    ...?audio?.parts,
  ]);

  /// [payload] carrying [fingerprint], so the next rebuild can read back what
  /// this entry was armed with straight from the pending list.
  NotificationPayload get stampedPayload => NotificationPayload(
    type: payload.type,
    data: {...payload.data, AdhanWindowDiff.payloadKey: fingerprint},
  );
}

/// The native full-adhan alarm half of a [_PlannedAlert].
class _PlannedAudio {
  const _PlannedAudio({
    required this.rawRes,
    required this.title,
    required this.body,
    required this.stopLabel,
    required this.openLabel,
    required this.prayerKey,
    required this.fullScreen,
    required this.volume,
    required this.vibrate,
    required this.duaAfter,
  });

  final String rawRes;
  final String title;
  final String body;
  final String stopLabel;
  final String openLabel;
  final String prayerKey;
  final bool fullScreen;
  final int volume;
  final bool vibrate;
  final bool duaAfter;

  List<Object> get parts => [
    rawRes,
    title,
    body,
    stopLabel,
    openLabel,
    prayerKey,
    fullScreen,
    volume,
    vibrate,
    duaAfter,
  ];
}

/// What a [AdhanScheduler.reschedule] call asked for, merged across calls that
/// arrive while a pass is already running.
class _RescheduleArgs {
  const _RescheduleArgs({
    required this.useCachedLocation,
    required this.armAudioAlarms,
    required this.force,
  });

  final bool useCachedLocation;
  final bool armAudioAlarms;
  final bool force;

  /// The most demanding of both: a live fix, the native alarms, a full re-arm.
  _RescheduleArgs merge(_RescheduleArgs other) => _RescheduleArgs(
    useCachedLocation: useCachedLocation && other.useCachedLocation,
    armAudioAlarms: armAudioAlarms || other.armAudioAlarms,
    force: force || other.force,
  );
}
