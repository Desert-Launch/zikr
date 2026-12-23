import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:quran/core/extension/build_context.dart';
import 'package:quran/core/theme/app_text_styles.dart';

/// A colored category tile in the azkar home grid. Shows an emoji, the category
/// title and an item count (or a "browse" hint when [count] is negative).
class WAzkarCategoryCard extends StatelessWidget {
  const WAzkarCategoryCard({
    super.key,
    required this.title,
    required this.count,
    required this.color,
    required this.emoji,
    required this.onTap,
  });

  final String title;
  final int count;
  final Color color;
  final String emoji;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16.r),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 9, offset: const Offset(0, 5))],
        ),
        child: Stack(
          children: [
            PositionedDirectional(
              top: -37.h,
              end: -37.w,
              child: Container(
                width: 70.r,
                height: 70.r,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.07)),
              ),
            ),
            // One column rather than two overlaid layers, so with a large
            // system font the title stacks under the emoji instead of over it.
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 15, top: 15),
                  // The emoji is the card's icon, so like an Icon it keeps its
                  // size when the system font grows; only the text scales.
                  child: Text(
                    emoji,
                    textScaler: TextScaler.noScaling,
                    style: AppTextStyles.white24W400.copyWith(fontSize: 30.sp),
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.isTablet ? AppTextStyles.white18W500 : AppTextStyles.white12W500,
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              count >= 0 ? '$count ${'azkar_items_suffix'.tr()}' : 'azkar_browse'.tr(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.isTablet
                                  ? AppTextStyles.white14W500
                                  : AppTextStyles.white12W400.copyWith(fontSize: 10.sp),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 4.w),
                      Icon(Icons.chevron_right_rounded, color: Colors.white.withValues(alpha: 0.72), size: 18.r),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
