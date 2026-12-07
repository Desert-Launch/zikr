import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:quran/core/assets/assets.gen.dart';
import 'package:quran/core/responsive/responsive_extensions.dart';
import 'package:quran/core/theme/app_colors.dart';
import 'package:quran/core/theme/app_text_styles.dart';
import 'package:quran/core/theme/brand_colors.dart';
import 'package:quran/core/utils/helper/link_helper.dart';
import 'package:quran/core/widgets/w_app_button.dart';
import 'package:quran/modules/app_update/domain/entities/e_app_update.dart';

/// The force-update screen: the app icon, why the app is held, and one way
/// out — the store listing. No close, skip or later.
///
/// Drawn by [WForceUpdateGate] above the Navigator, so it carries its own
/// [Material] and scrolls when the height runs short (the reader can leave the
/// app in landscape).
class WForceUpdateView extends StatelessWidget {
  const WForceUpdateView({super.key, required this.update});

  final EAppUpdate update;

  /// Keeps the column phone-width on tablets.
  static const double _maxContentWidth = 440;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final storeVersion = update.storeVersion;
    return Material(
      color: brand.background,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.55),
            radius: 0.9,
            colors: [brand.primary.withValues(alpha: 0.12), brand.background],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 16.h),
                        child: Column(
                          children: [
                            const Spacer(flex: 3),
                            const _AppBadge(),
                            SizedBox(height: 36.h),
                            Text(
                              'app_update_title'.tr(),
                              textAlign: TextAlign.center,
                              style: AppTextStyles.ink22W900,
                            ),
                            SizedBox(height: 12.h),
                            Text(
                              'app_update_body'.tr(),
                              textAlign: TextAlign.center,
                              style: AppTextStyles.grey16W400.copyWith(height: 1.8),
                            ),
                            if (storeVersion != null) ...[
                              SizedBox(height: 24.h),
                              _VersionChip(from: update.installedVersion, to: storeVersion),
                            ],
                            const Spacer(flex: 4),
                            SizedBox(height: 24.h),
                            WAppButton(
                              title: 'app_update_button'.tr(),
                              onTap: () => LinkHelper.open(Uri.parse(update.storeUrl)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The app icon on two faint rings, echoing the rings on the icon itself.
class _AppBadge extends StatelessWidget {
  const _AppBadge();

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final icon = 104.rCapped(128);
    return SizedBox.square(
      dimension: icon * 1.9,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _Ring(size: icon * 1.9, color: brand.primary.withValues(alpha: 0.06)),
          _Ring(size: icon * 1.45, color: brand.primary.withValues(alpha: 0.10)),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(icon * 0.22),
              boxShadow: [
                BoxShadow(
                  color: brand.primaryDark.withValues(alpha: 0.30),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Assets.images.appIcon.image(
              width: icon,
              height: icon,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );
}

/// "installed → store" in a gold pill. The arrow mirrors in RTL, so it always
/// points from the current version to the new one.
class _VersionChip extends StatelessWidget {
  const _VersionChip({required this.from, required this.to});

  final String from;
  final String to;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: AppColorsLight.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: AppColorsLight.accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(from, style: AppTextStyles.grey14W500),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: Icon(Icons.arrow_forward_rounded, size: 16.r, color: AppColorsLight.accent),
          ),
          Text(to, style: AppTextStyles.ink14W700.copyWith(color: AppColorsLight.primary)),
        ],
      ),
    );
  }
}
