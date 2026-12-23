import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Single prayer chip: tinted circle glyph, label, and time.
class WHomePrayerChip extends StatelessWidget {
  const WHomePrayerChip({super.key, required this.label, required this.time, required this.style});

  final String label;
  final String time;
  final ({Color color, String emoji}) style;

  @override
  Widget build(BuildContext context) {
    // Six chips share one row, so a large system font can't widen them. Text
    // grows up to 1.3x here — the most six times fit side by side — so all six
    // stay one size; past that, each FittedBox shrinks its line to the slot
    // rather than truncating it or letting neighbouring times run together.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 2.w),
        child: Column(
          children: [
            Container(
              width: 46.r,
              height: 46.r,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: style.color.withValues(alpha: 0.16)),
              child: Text(style.emoji, style: TextStyle(fontSize: 22.sp)),
            ),
            SizedBox(height: 8.h),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(fontSize: 12.sp, color: Colors.grey[700]),
              ),
            ),
            SizedBox(height: 2.h),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                time,
                maxLines: 1,
                style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: const Color(0xFF252525)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
