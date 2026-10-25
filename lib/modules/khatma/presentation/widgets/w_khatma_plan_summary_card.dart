import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:quran/core/extension/string_extensions.dart';
import 'package:quran/core/services/routes/routes_names.dart';
import 'package:quran/core/theme/app_text_styles.dart';
import 'package:quran/modules/khatma/presentation/cubits/s_khatma.dart';

/// Active-plan summary card (completed/total + plan name) on the tracker screen.
class WKhatmaPlanSummaryCard extends StatelessWidget {
  const WKhatmaPlanSummaryCard({super.key, required this.state});

  final SKhatma state;

  @override
  Widget build(BuildContext context) {
    final metadata = state.metadata;
    if (metadata == null) return const SizedBox.shrink();
    return InkWell(
      borderRadius: BorderRadius.circular(20.r),
      onTap: () => Modular.to.pushNamed(KhatmaRoutes.fullWirds(metadata.id)),
      child: Container(
        height: 75.h,
        padding: EdgeInsetsDirectional.fromSTEB(20.w, 0, 20.w, 0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: const Color(0xFFDDE6E0)),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 8, offset: const Offset(0, 3)),
          ],
        ),
        child: Row(
          children: [
            Text('khatma_all_wirds'.translated, style: AppTextStyles.ink20W400),
            const Spacer(),
            Text('${state.wirds.length}', style: AppTextStyles.grey18W400),
            SizedBox(width: 2.w),
            Icon(Icons.chevron_right_rounded, size: 30.r, color: const Color(0xFF6B6B6B)),
          ],
        ),
      ),
    );
  }
}
