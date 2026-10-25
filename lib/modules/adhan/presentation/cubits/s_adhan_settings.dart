import 'package:equatable/equatable.dart';
import 'package:quran/modules/adhan/data/models/m_adhan.dart';
import 'package:quran/modules/adhan/services/adhan_audio_alarms.dart';

class SAdhanSettings extends Equatable {
  const SAdhanSettings({
    this.loading = true,
    this.enabled = true,
    this.notifyForPrayer = const [true, true, true, true, true],
    this.playbackMode = 'full',
    this.androidBackgroundFullAdhan = true,
    this.fullScreenAlarm = true,
    this.alarmPermissions = const AdhanAlarmPermissions(),
    this.manufacturer = '',
    this.vibrate = false,
    this.adhanVolume = 50,
    this.duaAfterAdhan = true,
    this.preNotifyMinutesPerPrayer = const {},
    this.selectedVoice,
    this.voiceIdPerPrayer = const {},
    this.voicePerPrayer = const {},
    this.hasPermission = true,
    this.needsDefaultDownload = false,
    this.pendingDownloadVoiceId,
    this.retryingDownload = false,
    this.showBatteryNote = false,
    this.error,
  });

  final bool loading;
  final bool enabled;

  /// fajr/dhuhr/asr/maghrib/isha order.
  final List<bool> notifyForPrayer;
  final String playbackMode; // 'clip' | 'full'
  final bool androidBackgroundFullAdhan;

  /// Raise the unmissable over-the-lockscreen alarm rather than a plain
  /// notification. See [MAdhanSettings.fullScreenAlarm].
  final bool fullScreenAlarm;

  /// Live snapshot of the OS grants the alarm depends on. Drives the readiness
  /// card — everything granted means the card is hidden entirely.
  final AdhanAlarmPermissions alarmPermissions;

  /// Lowercase device manufacturer, used to pick the OEM-specific autostart
  /// guidance copy. Empty off Android.
  final String manufacturer;

  /// Vibrate with the adhan. Android routes to a vibrating channel twin from
  /// the next app start; iOS only uses it for the in-app ringing haptic. See
  /// [MAdhanSettings.vibrate].
  final bool vibrate;

  /// Adhan loudness 0–100. See [MAdhanSettings.adhanVolume] — Android boosts
  /// the system ALARM stream, iOS can only scale in-app playback.
  final int adhanVolume;

  /// Play the du'a after the adhan and hold the full-screen alarm open for it.
  /// Android-only. See [MAdhanSettings.duaAfterAdhan].
  final bool duaAfterAdhan;

  /// Per-prayer pre-notify offset in minutes, keyed by prayer key. Missing
  /// key = off.
  final Map<String, int> preNotifyMinutesPerPrayer;
  /// The default voice; null until one is chosen.
  final MAdhan? selectedVoice;
  final Map<String, String> voiceIdPerPrayer;

  /// The voice each prayer plays, falling back to [selectedVoice]. Kept as
  /// voices rather than names so the UI names them in the current language —
  /// this cubit is app-wide and outlives a language switch.
  final Map<String, MAdhan> voicePerPrayer;
  final bool hasPermission;

  /// True when the selected default voice is a downloadable (remote) voice
  /// whose full file hasn't been fetched yet — e.g. the first-launch download
  /// failed offline. Drives the retry prompt.
  final bool needsDefaultDownload;

  /// The voice id the retry prompt should (re)download. Null when nothing is
  /// pending.
  final String? pendingDownloadVoiceId;

  /// True while a retry download is in flight (shows a spinner in the prompt).
  final bool retryingDownload;

  /// True on Android when the app isn't exempt from battery optimization, so
  /// the OS may delay/kill exact alarms. Drives the battery guidance note.
  final bool showBatteryNote;
  final String? error;

  SAdhanSettings copyWith({
    bool? loading,
    bool? enabled,
    List<bool>? notifyForPrayer,
    String? playbackMode,
    bool? androidBackgroundFullAdhan,
    bool? fullScreenAlarm,
    AdhanAlarmPermissions? alarmPermissions,
    String? manufacturer,
    bool? vibrate,
    bool? duaAfterAdhan,
    int? adhanVolume,
    Map<String, int>? preNotifyMinutesPerPrayer,
    MAdhan? selectedVoice,
    Map<String, String>? voiceIdPerPrayer,
    Map<String, MAdhan>? voicePerPrayer,
    bool? hasPermission,
    bool? needsDefaultDownload,
    String? pendingDownloadVoiceId,
    bool? retryingDownload,
    bool? showBatteryNote,
    String? error,
    bool clearError = false,
  }) {
    return SAdhanSettings(
      loading: loading ?? this.loading,
      enabled: enabled ?? this.enabled,
      notifyForPrayer: notifyForPrayer ?? this.notifyForPrayer,
      playbackMode: playbackMode ?? this.playbackMode,
      androidBackgroundFullAdhan:
          androidBackgroundFullAdhan ?? this.androidBackgroundFullAdhan,
      fullScreenAlarm: fullScreenAlarm ?? this.fullScreenAlarm,
      alarmPermissions: alarmPermissions ?? this.alarmPermissions,
      manufacturer: manufacturer ?? this.manufacturer,
      vibrate: vibrate ?? this.vibrate,
      duaAfterAdhan: duaAfterAdhan ?? this.duaAfterAdhan,
      adhanVolume: adhanVolume ?? this.adhanVolume,
      preNotifyMinutesPerPrayer:
          preNotifyMinutesPerPrayer ?? this.preNotifyMinutesPerPrayer,
      selectedVoice: selectedVoice ?? this.selectedVoice,
      voiceIdPerPrayer: voiceIdPerPrayer ?? this.voiceIdPerPrayer,
      voicePerPrayer: voicePerPrayer ?? this.voicePerPrayer,
      hasPermission: hasPermission ?? this.hasPermission,
      needsDefaultDownload: needsDefaultDownload ?? this.needsDefaultDownload,
      pendingDownloadVoiceId:
          pendingDownloadVoiceId ?? this.pendingDownloadVoiceId,
      retryingDownload: retryingDownload ?? this.retryingDownload,
      showBatteryNote: showBatteryNote ?? this.showBatteryNote,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    loading,
    enabled,
    notifyForPrayer,
    playbackMode,
    androidBackgroundFullAdhan,
    fullScreenAlarm,
    alarmPermissions,
    manufacturer,
    vibrate,
    duaAfterAdhan,
    adhanVolume,
    preNotifyMinutesPerPrayer,
    selectedVoice,
    voiceIdPerPrayer,
    voicePerPrayer,
    hasPermission,
    needsDefaultDownload,
    pendingDownloadVoiceId,
    retryingDownload,
    showBatteryNote,
    error,
  ];
}
