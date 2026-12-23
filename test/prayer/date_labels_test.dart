import 'package:flutter_test/flutter_test.dart';
import 'package:quran/core/utils/helper/date_labels.dart';

void main() {
  // The day on the widget mock: Saturday 29 August 2026 = 16 Rabi al-Awwal 1448.
  final mockDay = DateTime(2026, 8, 29);

  group('DateLabels', () {
    test('weekday in both languages', () {
      expect(DateLabels.weekday(mockDay, lang: 'ar'), 'السبت');
      expect(DateLabels.weekday(mockDay, lang: 'en'), 'Saturday');
    });

    test('gregorian in both languages', () {
      expect(DateLabels.gregorian(mockDay, lang: 'ar'), '29 أغسطس 2026');
      expect(DateLabels.gregorian(mockDay, lang: 'en'), '29 August 2026');
    });

    test('short forms abbreviate English only', () {
      expect(DateLabels.weekday(mockDay, lang: 'en', short: true), 'Sat');
      expect(DateLabels.gregorian(mockDay, lang: 'en', short: true), '29 Aug 2026');
      expect(DateLabels.weekday(mockDay, lang: 'ar', short: true), 'السبت');
      expect(DateLabels.gregorian(mockDay, lang: 'ar', short: true), '29 أغسطس 2026');
    });

    test('weekday + gregorian reads like the widget date row', () {
      expect(
        DateLabels.weekdayAndGregorian(mockDay, lang: 'ar'),
        'السبت، 29 أغسطس 2026',
      );
      expect(
        DateLabels.weekdayAndGregorian(mockDay, lang: 'en'),
        'Saturday, 29 August 2026',
      );
    });

    test('relativeDay: today, yesterday, then a short date', () {
      final now = DateTime(2026, 10, 12, 0, 10);
      expect(DateLabels.relativeDay(DateTime(2026, 10, 12, 0, 5), now: now, lang: 'ar'), 'اليوم');
      expect(DateLabels.relativeDay(DateTime(2026, 10, 11, 23, 50), now: now, lang: 'en'), 'Yesterday');
      expect(DateLabels.relativeDay(DateTime(2026, 10, 11, 0, 1), now: now, lang: 'ar'), 'أمس');
      expect(DateLabels.relativeDay(DateTime(2026, 10, 10, 9), now: now, lang: 'ar'), '10 أكتوبر');
      expect(DateLabels.relativeDay(DateTime(2026, 3, 1), now: now, lang: 'en'), '1 March');
    });

    test('relativeDay: other years keep the year', () {
      final now = DateTime(2026, 1, 1, 8);
      expect(DateLabels.relativeDay(DateTime(2025, 12, 31, 22), now: now, lang: 'en'), 'Yesterday');
      expect(DateLabels.relativeDay(DateTime(2025, 12, 30), now: now, lang: 'ar'), '30 ديسمبر 2025');
    });

    test('hijri matches the mock', () {
      expect(DateLabels.hijri(mockDay, lang: 'ar'), '16 ربيع الأول 1448 هـ');
      expect(DateLabels.hijri(mockDay, lang: 'en'), '16 Rabi al-Awwal 1448 AH');
    });

    test('hijri follows Umm al-Qura, not the arithmetic calendar', () {
      // Regression: the arithmetic calendar said 12 Rajab on this day;
      // Umm al-Qura (and Google) say 13.
      expect(DateLabels.hijri(DateTime(2026, 12, 22), lang: 'en'), '13 Rajab 1448 AH');
      expect(DateLabels.hijri(DateTime(2026, 12, 22), lang: 'ar'), '13 رجب 1448 هـ');
      // Umm al-Qura began 1447 on 26 June 2025, a day before the arithmetic one.
      expect(DateLabels.hijri(DateTime(2025, 6, 25), lang: 'en'), '29 Dhu al-Hijjah 1446 AH');
      expect(DateLabels.hijri(DateTime(2025, 6, 26), lang: 'en'), '1 Muharram 1447 AH');
    });

    test('hijri falls back to the arithmetic calendar outside the table', () {
      // The Umm al-Qura table ends in November 2077.
      expect(DateLabels.hijri(DateTime(2100, 1, 1), lang: 'en'), '19 Shawwal 1523 AH');
    });
  });
}
