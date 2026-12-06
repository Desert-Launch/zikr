import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:quran/core/theme/app_colors.dart';
import 'package:quran/core/theme/brand_colors.dart';

/// Shown when Recite is tapped with the microphone blocked — the system won't
/// prompt again, so the only way back is the app's page in system settings.
class WReciteMicDialog extends StatelessWidget {
  const WReciteMicDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const WReciteMicDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return AlertDialog(
      backgroundColor: brand.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
      titlePadding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 0),
      contentPadding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 0),
      actionsPadding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 12.h),
      title: Row(
        children: [
          Container(
            width: 40.r,
            height: 40.r,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColorsLight.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.mic_off_rounded,
              color: AppColorsLight.primary,
              size: 22.r,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              'recite_mic_title'.tr(),
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w800,
                color: brand.onSurface,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        'recite_mic_blocked'.tr(),
        style: TextStyle(fontSize: 13.sp, height: 1.6, color: brand.muted),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'common_cancel'.tr(),
            style: TextStyle(color: brand.muted, fontWeight: FontWeight.w700),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColorsLight.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.r),
            ),
          ),
          onPressed: () {
            Navigator.pop(context);
            openAppSettings();
          },
          child: Text(
            'recite_open_settings'.tr(),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
