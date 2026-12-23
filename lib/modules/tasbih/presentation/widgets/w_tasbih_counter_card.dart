import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:quran/core/theme/app_colors.dart';
import 'package:quran/core/theme/app_text_styles.dart';
import 'package:quran/modules/tasbih/domain/entities/e_tasbih_phrase.dart';
import 'package:quran/modules/tasbih/presentation/cubits/s_tasbih.dart';

class WTasbihCounterCard extends StatelessWidget {
  const WTasbihCounterCard({
    super.key,
    required this.state,
    required this.totalToday,
    required this.green,
    required this.onTap,
    required this.onReset,
    this.large = false,
  });

  final STasbih state;
  final int totalToday;
  final Color green;
  final VoidCallback onTap;
  final VoidCallback onReset;

  /// A size up — phrase, ring and padding — for a screen that has the one
  /// card as its centrepiece (salawat).
  final bool large;

  @override
  Widget build(BuildContext context) {
    // The phrase itself stays Arabic; non-Arabic UIs get its meaning under it.
    final meaning = ETasbihPhrase.of(state.zekrAr)?.meaningKey.tr() ?? '';
    return InkWell(
      borderRadius: BorderRadius.circular(16.r),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(large ? 24.r : 20.r),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 14, offset: Offset(0, 5))],
        ),
        child: Column(
          children: [
            Text(
              state.zekrAr,
              textAlign: TextAlign.center,
              style: AppTextStyles.ink22W700.copyWith(
                color: Color(0xFF0D7E5E),
                fontSize: large ? 27.sp : null,
              ),
            ),
            if (meaning.isNotEmpty) ...[
              SizedBox(height: 4.h),
              Text(meaning, textAlign: TextAlign.center, style: AppTextStyles.grey14W400),
            ],
            SizedBox(height: large ? 32.h : 28.h),
            Container(
              width: large ? 172.r : 146.r,
              height: large ? 172.r : 146.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: green, width: 6),
                boxShadow: [BoxShadow(color: green.withValues(alpha: 0.1), blurRadius: 30, spreadRadius: 10)],
              ),
              // The ring is a fixed size, so its contents shrink as one block to
              // fit inside it — a long count or a large system font scales the
              // count, target and bar together instead of spilling past the rim.
              child: Padding(
                padding: EdgeInsets.all(14.r),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    children: [
                      Text('${state.count}', style: AppTextStyles.ink24W500.copyWith(fontSize: large ? 42.sp : 35.sp)),
                      Text(
                        '${'tasbih_of'.tr()} ${state.target}',
                        style: AppTextStyles.grey12W400.copyWith(fontSize: 10.sp),
                      ),
                      SizedBox(height: 4.h),
                      SizedBox(
                        width: 60.w,
                        child: LinearProgressIndicator(
                          value: state.progress,
                          minHeight: 6.h,
                          color: green,
                          backgroundColor: const Color(0xFFE8E7E2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: 28.h),
            Divider(indent: 20.w, endIndent: 20.w, color: green.withValues(alpha: 0.16)),
            SizedBox(height: 6.h),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18.0),

              // spaceBetween, not a Spacer: the reset pill is Flexible so a large
              // system font wraps its label instead of overflowing the row, and a
              // Spacer would claim half the free space it needs.
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: InkWell(
                      onTap: () => _confirmReset(context),
                      child: Container(
                        constraints: BoxConstraints(minWidth: 120.w, minHeight: 32.h),
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                        decoration: BoxDecoration(
                          color: Color(0xFFF8F7F4),
                          border: Border.all(color: green.withValues(alpha: 0.2)),
                          borderRadius: BorderRadius.circular(20.r),
                          boxShadow: [BoxShadow(color: green.withValues(alpha: 0.2), blurRadius: 5, spreadRadius: 1)],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.restart_alt_rounded, size: 16, color: Colors.black),
                            SizedBox(width: 4.w),
                            Flexible(child: Text('tasbih_reset_counter'.tr(), style: AppTextStyles.ink12W500)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // A round 48-pt badge up to three digits; beyond that
                      // it widens into a pill around the number rather than
                      // letting four-plus digits spill out of a fixed box.
                      Container(
                        constraints: BoxConstraints(minWidth: 48.w, minHeight: 48.h),
                        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                        decoration: BoxDecoration(color: Color(0xFFF8F7F4), borderRadius: BorderRadius.circular(50.r)),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text(
                            '$totalToday',
                            style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700, color: Colors.black87),
                          ),
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        'tasbih_today_total'.tr(),
                        style: TextStyle(fontSize: 12.sp, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Asks before wiping the count; a zero count has nothing to lose, so it
  /// skips the prompt.
  Future<void> _confirmReset(BuildContext context) async {
    if (state.count == 0) return onReset();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('tasbih_reset_confirm_title'.tr(), style: AppTextStyles.ink18W700),
        content: Text('tasbih_reset_confirm_body'.tr(), style: AppTextStyles.grey14W400),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('common_cancel'.tr(), style: AppTextStyles.grey14W500),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'tasbih_reset_counter'.tr(),
              style: AppTextStyles.ink14W700.copyWith(color: AppColorsLight.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) onReset();
  }
}
