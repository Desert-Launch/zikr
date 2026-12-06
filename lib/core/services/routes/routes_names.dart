import 'package:quran/modules/quran/domain/entities/param_ayah_range.dart';
import 'package:quran/modules/quran/domain/entities/param_ayah_ref.dart';

/// Centralised, type-safe route names for the whole app.
///
/// Every route literal lives here — UI code calls `Modular.to.navigate(...)`,
/// never a raw string. Helpers like `readerFromAyah(2, 255)` build URLs with
/// query params.
class RoutesNames {
  RoutesNames._();

  static const String splash = '/';

  // Module base paths (mounted in [AppModule.routes]).
  static const String authBase = '/auth/';
  static const String onboardingBase = '/onboarding/';
  static const String homeBase = '/home/';
  static const String quranBase = '/quran/';
  static const String prayerBase = '/prayer/';
  static const String adhanBase = '/adhan/';
  static const String radioBase = '/radio/';
  static const String liveBase = '/live/';
  static const String reciteBase = '/recite/';
  static const String azkarBase = '/azkar/';
  static const String tasbihBase = '/tasbih/';
  static const String remindersBase = '/reminders/';
  static const String mosquesBase = '/mosques/';
  static const String qiblaBase = '/qibla/';
  static const String khatmaBase = '/khatma/';
  static const String settingsBase = '/settings/';
  static const String legalBase = '/legal/';
}

class PrayerRoutes {
  PrayerRoutes._();

  /// Sub-routes within the prayer module ('/prayer/').
  static const String times = '/';
}

class AdhanRoutes {
  AdhanRoutes._();

  /// Sub-route within the adhan module ('/adhan/').
  static const String notifications = '/notifications';
  static const String picker = '/picker';

  /// Full-screen in-app adhan alarm, shown when the app is already foregrounded
  /// at prayer time. The killed-app case is handled natively instead
  /// (AdhanAlarmActivity on Android, AlarmKit/critical alerts on iOS).
  static const String ringing = '/ringing';

  static String overview() => RoutesNames.adhanBase;
  static String notificationsScreen() =>
      '${RoutesNames.adhanBase}notifications';
  static String voicePicker(String prayerKey) =>
      '${RoutesNames.adhanBase}picker?prayer=$prayerKey';
  static String ringingScreen(String prayerKey) =>
      '${RoutesNames.adhanBase}ringing?prayer=$prayerKey';
}

class RadioRoutes {
  RadioRoutes._();

  /// Sub-route within the radio module ('/radio/').
  static const String home = '/';

  static String fullHome() => RoutesNames.radioBase;
}

class LiveRoutes {
  LiveRoutes._();

  /// Channel-picker sub-route within the live module ('/live/').
  static const String home = '/';

  /// Player sub-route ('/live/player') — takes a `channel` query param.
  static const String player = '/player';

  static String fullHome() => RoutesNames.liveBase;

  /// Player for a specific channel by its selection [channelId] (e.g. 'makkah').
  static String playerFor(String channelId) =>
      '${RoutesNames.liveBase}player?channel=$channelId';
}

class ReciteRoutes {
  ReciteRoutes._();

  /// Recitation-check web page sub-route within the recite module ('/recite/').
  /// Open it through the microphone gate on Home, never directly.
  static const String home = '/';

  static String fullHome() => RoutesNames.reciteBase;
}

class QuranRoutes {
  QuranRoutes._();

  static const String surahList = '/';

  /// Entry gate ('/quran/entry'). Resolves where the module should actually
  /// open — the reader on the last-read page, or the index on a first visit —
  /// then replaces itself. Use this from Home, not [surahList].
  static const String entry = '/entry';
  static const String reader = '/reader';
  static const String reciterPicker = '/reciter';
  static const String settings = '/settings';
  static const String reciterDownloads = '/reciter-downloads';
  static const String reciterSurahs = '/reciter-surahs';
  static const String bookmarks = '/bookmarks';
  static const String search = '/search';
  static const String tafsir = '/tafsir';
  static const String tafsirLibrary = '/tafsir-library';

  static String fullSurahList() => RoutesNames.quranBase;
  static String fullEntry() => '${RoutesNames.quranBase}entry';
  static String readerFromPage(int page) =>
      '${RoutesNames.quranBase}reader?page=$page';
  static String readerFromAyah(int surah, int ayah) =>
      '${RoutesNames.quranBase}reader?surah=$surah&ayah=$ayah';

  /// Opens the reader on a wird: lands on [focus] (the wird's first ayah
  /// unless told otherwise) and keeps both ends of [range] tinted so the
  /// reader can see where the wird starts and where it stops.
  static String readerForRange(ParamAyahRange range, {ParamAyahRef? focus}) {
    final at = focus ?? range.start;
    return '${RoutesNames.quranBase}reader'
        '?surah=${at.surah}&ayah=${at.ayah}'
        '&from=${range.start.key}&to=${range.end.key}';
  }

  static String fullReciterPicker() => '${RoutesNames.quranBase}reciter';
  static String fullSettings() => '${RoutesNames.quranBase}settings';
  static String fullReciterDownloads() =>
      '${RoutesNames.quranBase}reciter-downloads';
  static String reciterSurahsFor(String reciterId) =>
      '${RoutesNames.quranBase}reciter-surahs?reciter=$reciterId';
  static String fullBookmarks() => '${RoutesNames.quranBase}bookmarks';
  static String tafsirForAyah(int surah, int ayah) =>
      '${RoutesNames.quranBase}tafsir?surah=$surah&ayah=$ayah';
  static String fullTafsirLibrary() => '${RoutesNames.quranBase}tafsir-library';
}

class AzkarRoutes {
  AzkarRoutes._();

  static const String home = '/';
  static const String other = '/other';
  static const String category = '/category';
  static const String player = '/player';
  static const String favorites = '/favorites';

  static String fullHome() => RoutesNames.azkarBase;
  static String fullOther() => '${RoutesNames.azkarBase}other';
  static String fullCategory(String categoryId) =>
      '${RoutesNames.azkarBase}category?category=$categoryId';
  static String fullPlayer(String categoryId, {int item = 0}) =>
      '${RoutesNames.azkarBase}player?category=$categoryId&item=$item';
  static String fullFavorites() => '${RoutesNames.azkarBase}favorites';
}

class TasbihRoutes {
  TasbihRoutes._();

  static const String counter = '/';
  static const String history = '/history';
  static const String hourly = '/hourly';
  static const String salawat = '/salawat';
  static String fullHistory() => '${RoutesNames.tasbihBase}history';
  static String fullHourly() => '${RoutesNames.tasbihBase}hourly';
  static String fullSalawat() => '${RoutesNames.tasbihBase}salawat';
}

class RemindersRoutes {
  RemindersRoutes._();

  static const String list = '/';
  static const String form = '/form';
  static String fullForm({String? id}) =>
      '${RoutesNames.remindersBase}form${id != null ? '?id=$id' : ''}';
}

class MosquesRoutes {
  MosquesRoutes._();

  /// Nearest-mosques list ('/mosques/').
  static const String nearby = '/';

  static String fullNearby() => RoutesNames.mosquesBase;
}

class QiblaRoutes {
  QiblaRoutes._();

  static const String compass = '/';
}

class KhatmaRoutes {
  KhatmaRoutes._();

  static const String home = '/';
  static const String plans = '/plans';
  static const String wirds = '/wirds';
  static const String tracker = '/tracker';
  static const String completed = '/completed';
  static const String history = '/history';

  static String fullHome() => RoutesNames.khatmaBase;
  static String fullPlans() => '${RoutesNames.khatmaBase}plans';
  static String fullWirds(int planId) =>
      '${RoutesNames.khatmaBase}wirds?plan=$planId';
  static String fullTracker() => '${RoutesNames.khatmaBase}tracker';
  static String fullCompleted() => '${RoutesNames.khatmaBase}completed';
  static String fullHistory() => '${RoutesNames.khatmaBase}history';
}

class LegalRoutes {
  LegalRoutes._();

  static const String privacy = '/privacy';
  static const String terms = '/terms';
  static const String about = '/about';

  static String fullPrivacy() => '${RoutesNames.legalBase}privacy';
  static String fullTerms() => '${RoutesNames.legalBase}terms';
  static String fullAbout() => '${RoutesNames.legalBase}about';
}

class OnboardingRoutes {
  OnboardingRoutes._();

  /// First step: the language, so everything after it — the privacy policy
  /// included — reads in the language the user picked.
  static const String language = '/';

  /// The privacy policy, which must be accepted to go on.
  static const String privacy = '/privacy';
  static const String pager = '/pager';
  static const String location = '/location';

  /// Android-only step: the two OS grants the full-screen adhan needs.
  static const String alarm = '/alarm';

  /// Last step: what is switched on by default, and where to change it.
  static const String defaults = '/defaults';
  static String fullPrivacy() => '${RoutesNames.onboardingBase}privacy';
  static String fullPager() => '${RoutesNames.onboardingBase}pager';
  static String fullLocation() => '${RoutesNames.onboardingBase}location';
  static String fullAlarm() => '${RoutesNames.onboardingBase}alarm';
  static String fullDefaults() => '${RoutesNames.onboardingBase}defaults';
}

class HomeRoutes {
  HomeRoutes._();

  static const String dashboard = '/';
}

class SettingsRoutes {
  SettingsRoutes._();

  static const String main = '/';
  static const String contact = '/contact';
  static const String share = '/share';
  static const String rate = '/rate';

  static String fullMain() => RoutesNames.settingsBase;
  static String fullContact() => '${RoutesNames.settingsBase}contact';
  static String fullShare() => '${RoutesNames.settingsBase}share';
  static String fullRate() => '${RoutesNames.settingsBase}rate';
}

class AuthRoutes {
  AuthRoutes._();

  static const String login = '/';
  static const String register = '/register';
  static const String forgotPassword = '/forgot';
  static const String verifyOtp = '/otp';
  static const String resetPassword = '/reset';
  static const String registerSuccess = '/success';

  static String fullLogin() => RoutesNames.authBase;
  static String fullRegister() => '${RoutesNames.authBase}register';
  static String fullForgot() => '${RoutesNames.authBase}forgot';
  static String fullOtp(String email) =>
      '${RoutesNames.authBase}otp?email=${Uri.encodeQueryComponent(email)}';
  static String fullReset(String email, String otp) =>
      '${RoutesNames.authBase}reset?email=${Uri.encodeQueryComponent(email)}&otp=${Uri.encodeQueryComponent(otp)}';
  static String fullSuccess() => '${RoutesNames.authBase}success';
}
