import 'package:hijri/hijri_calendar.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// Human-readable date parts, shared by the prayer header and the home-screen
/// widget snapshot so the two can never disagree on what today is called.
///
/// Every method takes the language explicitly and only falls back to the
/// app's current one: the widget publisher renders for a language it is
/// handed, and the unit tests run without the localization plugin.
class DateLabels {
  DateLabels._();

  static const List<String> _arWeekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  static const List<String> _enWeekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _arMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  static const List<String> _enMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _arHijriMonths = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];
  static const List<String> _enHijriMonths = [
    'Muharram',
    'Safar',
    'Rabi al-Awwal',
    'Rabi al-Thani',
    'Jumada al-Awwal',
    'Jumada al-Thani',
    'Rajab',
    'Shaaban',
    'Ramadan',
    'Shawwal',
    'Dhu al-Qidah',
    'Dhu al-Hijjah',
  ];

  static bool _isArabic(String? lang) =>
      (lang ?? LocalizeAndTranslate.getLanguageCode()) == 'ar';

  /// `السبت` / `Saturday` — or `Sat` when [short]. Arabic names have no
  /// customary abbreviation, so they stay whole.
  static String weekday(DateTime date, {String? lang, bool short = false}) {
    if (_isArabic(lang)) return _arWeekdays[date.weekday - 1];
    final name = _enWeekdays[date.weekday - 1];
    return short ? name.substring(0, 3) : name;
  }

  /// `29 أغسطس 2026` / `29 August 2026` — or `29 Aug 2026` when [short].
  static String gregorian(DateTime date, {String? lang, bool short = false}) {
    final isArabic = _isArabic(lang);
    var month = (isArabic ? _arMonths : _enMonths)[date.month - 1];
    if (short && !isArabic) month = month.substring(0, 3);
    return '${date.day} $month ${date.year}';
  }

  /// A short, recency-aware day label for timestamps such as "saved at":
  /// `اليوم` / `Today`, `أمس` / `Yesterday`, otherwise `12 أكتوبر` /
  /// `12 October` — with the year appended only when it isn't [now]'s year.
  static String relativeDay(DateTime date, {DateTime? now, String? lang}) {
    final isArabic = _isArabic(lang);
    final today = now ?? DateTime.now();
    // Calendar-day difference, built from date-only values so DST shifts and
    // the time of day can't push "yesterday 23:50" into "today".
    final days = DateTime.utc(today.year, today.month, today.day)
        .difference(DateTime.utc(date.year, date.month, date.day))
        .inDays;
    if (days == 0) return isArabic ? 'اليوم' : 'Today';
    if (days == 1) return isArabic ? 'أمس' : 'Yesterday';
    final month = (isArabic ? _arMonths : _enMonths)[date.month - 1];
    return date.year == today.year ? '${date.day} $month' : '${date.day} $month ${date.year}';
  }

  /// Weekday and Gregorian date on one line, as the widget's date row reads:
  /// `السبت، 29 أغسطس 2026` / `Saturday, 29 August 2026`.
  static String weekdayAndGregorian(DateTime date, {String? lang}) {
    final comma = _isArabic(lang) ? '،' : ',';
    return '${weekday(date, lang: lang)}$comma ${gregorian(date, lang: lang)}';
  }

  /// `13 رجب 1448 هـ` / `13 Rajab 1448 AH`.
  ///
  /// Umm al-Qura, the calendar Saudi Arabia publishes and Google and iOS
  /// print, so the app agrees with what users check it against. The
  /// arithmetic calendar ran a day behind it (12 Rajab on 22 Dec 2026).
  static String hijri(DateTime date, {String? lang}) {
    final (day, month, year) = _ummAlQura(date) ?? _tabular(date);
    final isArabic = _isArabic(lang);
    final monthName = (isArabic ? _arHijriMonths : _enHijriMonths)[month - 1];
    return isArabic ? '$day $monthName $year هـ' : '$day $monthName $year AH';
  }

  /// (day, month, year) from the Umm al-Qura table, or null outside it: the
  /// table covers 1356–1500 AH (March 1937 to November 2077).
  static (int, int, int)? _ummAlQura(DateTime date) {
    try {
      final h = HijriCalendar.fromDate(date);
      return (h.hDay, h.hMonth, h.hYear);
    } on ArgumentError {
      return null;
    }
  }

  /// (day, month, year) on the tabular (arithmetic) Islamic calendar, via the
  /// Julian day number. Only a fallback outside the Umm al-Qura table, where
  /// it can sit a day off around a month boundary.
  static (int, int, int) _tabular(DateTime date) {
    final a = (14 - date.month) ~/ 12;
    final y = date.year + 4800 - a;
    final m = date.month + (12 * a) - 3;
    final julianDay =
        date.day +
        ((153 * m + 2) ~/ 5) +
        (365 * y) +
        (y ~/ 4) -
        (y ~/ 100) +
        (y ~/ 400) -
        32045;

    var l = julianDay - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - (10631 * n) + 354;
    final j =
        (((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719)) +
        ((l ~/ 5670) * ((43 * l) ~/ 15238));
    l =
        l -
        (((30 - j) ~/ 15) * ((17719 * j) ~/ 50)) -
        ((j ~/ 16) * ((15238 * j) ~/ 43)) +
        29;
    final month = (24 * l) ~/ 709;
    final day = l - ((709 * month) ~/ 24);
    final year = (30 * n) + j - 30;
    return (day, month, year);
  }
}
