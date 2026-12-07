/// Single source of truth for backend paths.
///
/// Keep these in sync with the mock interceptor handlers in
/// `lib/core/services/mock_backend/handlers/`.
class EndPoints {
  EndPoints._();

  // Auth
  static const String authLogin = '/auth/login';
  static const String authRegister = '/auth/register';
  static const String authForgot = '/auth/forgot-password';
  static const String authReset = '/auth/reset-password';
  static const String authVerifyOtp = '/auth/verify-otp';
  static const String authLogout = '/auth/logout';
  static const String authMe = '/auth/me';
  static const String authRefresh = '/auth/refresh';

  // Profile
  static const String usersProfile = '/users/profile';

  // Aladhan — prayer timings (free, no auth). Astronomical calculation is
  // done server-side; we supply coordinates and the user's calculation
  // preferences, and NOTHING else — no identity, no device id, no email.
  // Reached via a dedicated Dio in DSRemotePrayer, NOT the shared BaseDio,
  // so the app's Authorization header is never sent to a third party.
  static const String aladhanBase = 'https://api.aladhan.com/v1';

  /// One day: `/timings/{dd-MM-yyyy}` (bare `/timings` means today).
  static const String aladhanTimings = '/timings';

  /// A whole month: `/calendar/{yyyy}/{M}`. The endpoint the app actually
  /// lives on — one request covers a month of opens.
  static String aladhanCalendar(int year, int month) =>
      '/calendar/$year/$month';

  /// The supported calculation authorities. The source of truth for the
  /// method picker; the app ships only a stopgap list for a first run with no
  /// network.
  static const String aladhanMethods = '/methods';

  // mp3quran.net — live Quran radio catalogue (free, no auth). Reached via a
  // dedicated Dio in DSRemoteRadio, NOT the shared BaseDio, so the app's
  // Authorization header is never sent to a third party.
  static const String mp3QuranBase = 'https://mp3quran.net/api/v3';
  static const String mp3QuranRadios = '/radios';

  // YouTube — resolve a channel's CURRENT live video by reading its public
  // `/live` page (free, no auth, no API key). Reached via a dedicated Dio in
  // DSRemoteLive, NOT the shared BaseDio, so the app's Authorization header is
  // never sent to a third party.
  static const String youtubeBase = 'https://www.youtube.com';
  static String youtubeChannelLive(String channelId) =>
      '/channel/$channelId/live';

  // Quranic Universal Library (QUL) tafsir corpus — free, no auth. Files are
  // base64-encoded BZip2 JSON (`.json.txt`), one map of `surah:ayah -> {text}`
  // per book. Reached via a dedicated Dio in DSRemoteTafsir, NOT the shared
  // BaseDio, so the app's Authorization header never touches a third party.
  // `full_path` values live in the ETafsirBook catalog and are appended here.
  static const String tafsirBase = 'https://quran-backend-delta.vercel.app/';

  // Google Places API (New) — nearby mosques. Keyed by
  // `AppConfig.googleMapsApiKey`, sent as a header, never in the URL. Reached
  // via a dedicated Dio in DSRemoteMosques, NOT the shared BaseDio, so the
  // app's Authorization header is never sent to a third party. Only the
  // coordinates of the search centre leave the device.
  static const String googlePlacesBase = 'https://places.googleapis.com/v1';
  static const String googlePlacesSearchNearby = '/places:searchNearby';

  // Apple's public App Store lookup (free, no auth): the store's current
  // version of the app, for the force-update check. Reached via a dedicated
  // Dio in DSRemoteAppStore, NOT the shared BaseDio, so the app's
  // Authorization header is never sent to a third party. Only the app id and
  // a storefront country leave the device.
  static const String appStoreLookupBase = 'https://itunes.apple.com';
  static const String appStoreLookup = '/lookup';

  // Adhan voice catalog (host as JSON on your CDN). Lets NEW voices ship
  // without an app update. Empty = remote catalog disabled: the app uses the
  // bundled `assets/data/adhans.json` only and skips the network entirely.
  //
  // To enable: host the generated `adhan_catalog.json` (repo root) on any
  // public static host and paste its URL here, e.g.
  //   'https://cdn.yourapp.com/adhans/catalog.json'
  static const String adhanCatalog = '';
}
