import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:quran/core/assets/assets.gen.dart';
import 'package:quran/core/services/routes/routes_names.dart';
import 'package:quran/core/utils/helper/date_labels.dart';
import 'package:quran/core/utils/helper/time_format.dart';
import 'package:quran/modules/home/presentation/widgets/w_home_prayer_chip.dart';
import 'package:quran/modules/prayer/domain/entities/e_next_prayer.dart';
import 'package:quran/modules/prayer/domain/entities/e_prayer.dart';
import 'package:quran/modules/prayer/presentation/cubits/s_prayer_times.dart';

/// Per-prayer accent colour + emoji for the chip row.
({Color color, String emoji}) _prayerStyle(EPrayer prayer) => switch (prayer) {
  EPrayer.fajr => (color: const Color(0xFFE2705B), emoji: '🌅'),
  EPrayer.sunrise => (color: const Color(0xFFF2A33C), emoji: '☀️'),
  EPrayer.dhuhr => (color: const Color(0xFFF2C037), emoji: '🌤️'),
  EPrayer.asr => (color: const Color(0xFF3FA9C4), emoji: '🌥️'),
  EPrayer.maghrib => (color: const Color(0xFFE8743B), emoji: '🌇'),
  EPrayer.isha => (color: const Color(0xFF6C63B5), emoji: '🌙'),
};

String _prayerLabel(EPrayer prayer) => switch (prayer) {
  EPrayer.fajr => 'prayer_fajr'.tr(),
  EPrayer.sunrise => 'prayer_sunrise'.tr(),
  EPrayer.dhuhr => 'prayer_dhuhr'.tr(),
  EPrayer.asr => 'prayer_asr'.tr(),
  EPrayer.maghrib => 'prayer_maghrib'.tr(),
  EPrayer.isha => 'prayer_isha'.tr(),
};

const _ink = Color(0xFF252525);
const _hairline = Color(0xFFEDEAE3);
const _gold = Color(0xFFD6A72C);

/// The white card chrome shared by the real card and its placeholder, so the
/// two are the same size and the home layout doesn't shift when data lands.
class _PrayerCardShell extends StatelessWidget {
  const _PrayerCardShell({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18.r),
      onTap: () => Modular.to.pushNamed(RoutesNames.prayerBase),
      child: Container(
        padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 16.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Column(children: children),
      ),
    );
  }
}

/// Weekday + Gregorian date on the leading edge, Hijri on the trailing edge.
class _DateRow extends StatelessWidget {
  const _DateRow();

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final style = TextStyle(color: Colors.grey[600], fontSize: 12.sp, fontWeight: FontWeight.w500);
    return Row(
      children: [
        // Two lines each, so a large system font wraps both dates rather than
        // eating the Gregorian one with an ellipsis.
        Expanded(
          child: Text(
            // Short English names: the full ones crowd the Hijri date out.
            '${DateLabels.weekday(now, short: true)} · ${DateLabels.gregorian(now, short: true)}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        SizedBox(width: 12.w),
        Flexible(
          child: Text(DateLabels.hijri(now), maxLines: 2, overflow: TextOverflow.ellipsis, style: style),
        ),
      ],
    );
  }
}

/// The ذِكر emblem: the launcher artwork (beaded ring + wordmark on green)
/// clipped to a circle inside a thin gold ring.
class _ZikrBadge extends StatelessWidget {
  const _ZikrBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58.r,
      height: 58.r,
      padding: EdgeInsets.all(2.r),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _gold, width: 1.5.r),
      ),
      child: ClipOval(child: Assets.images.appIcon.image(fit: BoxFit.cover)),
    );
  }
}

Widget _divider() => Container(height: 1, color: _hairline);

/// The prayer card before any timings exist — while the location fix and the
/// timings fetch are still in flight, or after they failed with nothing cached
/// to fall back on.
///
/// Keeps the real card's shell (same date row, dividers, bar and chip row) so
/// the home layout doesn't shift when the data lands; only the head row swaps
/// the timing for a spinner or a retry hint. Tapping opens the prayer screen,
/// which owns the full error copy and the retry control.
class _PrayerCardPlaceholder extends StatelessWidget {
  const _PrayerCardPlaceholder({required this.status, required this.green});

  final PrayerLoadStatus status;
  final Color green;

  /// Spin unless the cubit has positively reported a failure. `idle` counts as
  /// loading — the cubit sits there between construction and the first refresh,
  /// and that gap is still "we don't have times yet" from the user's side.
  bool get _loading => status != PrayerLoadStatus.error && status != PrayerLoadStatus.permissionDenied;

  @override
  Widget build(BuildContext context) {
    return _PrayerCardShell(
      children: [
        const _DateRow(),
        SizedBox(height: 12.h),
        _divider(),
        SizedBox(height: 14.h),
        Row(
          children: [
            const _ZikrBadge(),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'prayer_next_label'.tr(),
                    style: TextStyle(color: Colors.grey[600], fontSize: 12.sp),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    _loading ? 'home_prayer_loading'.tr() : 'home_prayer_unavailable'.tr(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: _ink, fontSize: 15.sp, fontWeight: FontWeight.w700, height: 1.3),
                  ),
                ],
              ),
            ),
            SizedBox(width: 12.w),
            _loading
                ? SizedBox(
                    width: 22.r,
                    height: 22.r,
                    child: CircularProgressIndicator(strokeWidth: 2.5.r, color: green),
                  )
                : Icon(Icons.location_off_rounded, color: Colors.grey[500], size: 24.r),
          ],
        ),
        SizedBox(height: 16.h),
        // Empty track — the real card's progress bar with nothing elapsed.
        ClipRRect(
          borderRadius: BorderRadius.circular(6.r),
          child: SizedBox(height: 8.h, child: const ColoredBox(color: _hairline)),
        ),
        SizedBox(height: 16.h),
        _divider(),
        SizedBox(height: 14.h),
        Row(
          // Six chips like the real card, which lists the whole day.
          children: EPrayer.values
              .map(
                (p) => Expanded(
                  child: WHomePrayerChip(label: _prayerLabel(p), time: '--:--', style: _prayerStyle(p)),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

/// Home prayer card: today's dates, the next prayer with its countdown, the
/// window progress bar, and the day's six slots as a chip row.
class WHomePrayerCard extends StatelessWidget {
  const WHomePrayerCard({super.key, required this.state, required this.green});

  final SPrayerTimes state;
  final Color green;

  @override
  Widget build(BuildContext context) {
    // Nothing to show yet: the first launch has no cached timings, so the card
    // would otherwise render "now" as the next prayer and a row of `--:--`
    // chips — indistinguishable from real data. Show the fetch in progress.
    if (!state.hasTimes) {
      return _PrayerCardPlaceholder(status: state.status, green: green);
    }

    final next = state.nextPrayer;
    // Today's timings until the last salah has gone, then tomorrow's — a spent
    // day is not useful to look at. (The empty case returned above.) All six
    // slots, the featured next salah included: the row is the day's schedule,
    // and a prayer that left it while it was next read as missing.
    final slots = state.displaySlots;

    final caption = StringBuffer('prayer_next_label'.tr());
    if (state.cityName.isNotEmpty) {
      caption
        ..write(' ')
        ..write('home_timing'.tr().replaceFirst('{{city}}', state.cityName));
    }
    // Say so when the row has rolled over, otherwise tomorrow's times read as
    // today's and the card looks simply wrong.
    if (state.isShowingNextDay) {
      caption
        ..write(' · ')
        ..write('home_prayer_tomorrow'.tr());
    }

    final remaining = _remaining(next);

    return _PrayerCardShell(
      children: [
        const _DateRow(),
        SizedBox(height: 12.h),
        _divider(),
        SizedBox(height: 14.h),
        Row(
          children: [
            const _ZikrBadge(),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Caption and countdown share a line, the prayer name and its
                  // time share the next — each pair sits on one baseline.
                  //
                  // The caption line never truncates. On a phone the city and
                  // the "tomorrow" tag push it past the column, and an ellipsis
                  // ate exactly the part that says whose timing this is — so
                  // the whole line scales down together, caption and countdown
                  // at one size, until it fits. On a tablet it fits at full
                  // size and the box is a no-op.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          caption.toString(),
                          maxLines: 1,
                          style: TextStyle(color: Colors.grey[600], fontSize: 12.sp),
                        ),
                        if (remaining.isNotEmpty) ...[
                          SizedBox(width: 8.w),
                          Container(
                            width: 6.r,
                            height: 6.r,
                            decoration: BoxDecoration(color: green, shape: BoxShape.circle),
                          ),
                          SizedBox(width: 6.w),
                          Text(
                            remaining,
                            maxLines: 1,
                            style: TextStyle(color: Colors.grey[600], fontSize: 12.sp),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          next == null
                              ? 'prayer_title'.tr()
                              : 'home_next_prayer'.tr().replaceFirst('{{name}}', _prayerLabel(next.prayer)),
                          // Wraps under a large system font instead of
                          // cutting the prayer's name.
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: _ink, fontSize: 24.sp, fontWeight: FontWeight.w800),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      // The NEXT prayer's time — never the clock. Falling back
                      // to `now` put the current time here in the same green as
                      // a real timing, which read as "the next prayer is now".
                      Text(
                        next == null ? '--:--' : TimeFormat.h12Plain(next.time),
                        style: TextStyle(color: green, fontSize: 30.sp, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        _buildProgressBar(),
        SizedBox(height: 16.h),
        _divider(),
        SizedBox(height: 14.h),
        Row(
          children: slots
              .map(
                (slot) => Expanded(
                  child: WHomePrayerChip(
                    label: _prayerLabel(slot.prayer),
                    time: TimeFormat.h12Plain(slot.time),
                    style: _prayerStyle(slot.prayer),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  String _remaining(ENextPrayer? next) {
    if (next == null) return '';
    final diff = next.remaining;
    if (diff.isNegative) return '';
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    if (h <= 0) {
      return 'home_remaining_m'.tr().replaceFirst('{{m}}', '$m');
    }
    // Arabic says "ساعة", not "1 ساعة", for a single hour.
    if (h == 1) {
      return 'home_remaining_1hm'.tr().replaceFirst('{{m}}', '$m');
    }
    return 'home_remaining_hm'.tr().replaceFirst('{{h}}', '$h').replaceFirst('{{m}}', '$m');
  }

  /// Fraction of the window between the previous salah and the next one that has
  /// already elapsed: (now − prevPrayer) / (nextPrayer − prevPrayer).
  Widget _buildProgressBar() {
    final p = _progress();
    final filled = (p * 1000).round();
    return ClipRRect(
      borderRadius: BorderRadius.circular(6.r),
      child: SizedBox(
        height: 8.h,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: filled,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    colors: [green, _gold],
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 1000 - filled,
              child: const ColoredBox(color: _hairline),
            ),
          ],
        ),
      ),
    );
  }

  /// Fraction of the current prayer window that has elapsed:
  /// (now − previous salah) / (next salah − previous salah).
  double _progress() {
    final start = state.currentWindowStart;
    final next = state.nextPrayer;
    if (start == null || next == null) return 0;
    // Both ends are real timings from the schedule — including last night's
    // Isha before today's Fajr — so this needs no midnight special case and no
    // "today's times shifted by a day" approximation.
    final total = next.time.difference(start).inSeconds;
    if (total <= 0) return 0;
    final elapsed = DateTime.now().difference(start).inSeconds;
    return (elapsed / total).clamp(0.0, 1.0);
  }
}
