import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:quran/core/extension/build_context.dart';
import 'package:quran/core/theme/app_text_styles.dart';

/// Shared section label used across the khatma screens (plans, tracker, wirds).
///
/// Sits on the leading edge — right in Arabic, left in English — like the
/// other settings section labels. [padding] lets a call site keep its own
/// spacing; [aligned] wraps the label in an [Align] for parents that don't
/// stretch their children (the tracker screen).
class WKhatmaSectionLabel extends StatelessWidget {
  const WKhatmaSectionLabel(this.text, {super.key, this.padding, this.aligned = false});

  final String text;
  final EdgeInsetsGeometry? padding;
  final bool aligned;

  @override
  Widget build(BuildContext context) {
    final effectivePadding = padding ?? EdgeInsetsDirectional.only(start: 5.w, bottom: 6.h);
    // Fixed size on tablet (14 + 4), in step with the other settings section
    // labels — `.sp` would inflate this to ~22 instead.
    final label = Text(
      text,
      textAlign: TextAlign.start,
      style: AppTextStyles.grey14W500.copyWith(fontSize: context.isTablet ? 18 : null),
    );
    final padded = Padding(padding: effectivePadding, child: label);
    if (!aligned) return padded;
    return Align(alignment: AlignmentDirectional.centerStart, child: padded);
  }
}
