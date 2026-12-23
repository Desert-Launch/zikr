import 'package:flutter/material.dart';

/// Scrollable body for a page laid out as one [Column] that pins its last
/// children to the bottom (a [Spacer] / [Expanded]) or centres its content.
///
/// When the content fits, the child is stretched to the full viewport, so a
/// spacer still pushes the bottom children down and the page looks unchanged.
/// When it doesn't — a large system font, a short phone — the page scrolls
/// instead of overflowing and hiding whatever sits below the fold.
///
/// The child is measured through its intrinsic height, so it must not contain
/// a [LayoutBuilder] or an unbounded scrollable (a scrollable inside a
/// fixed-height [SizedBox] is fine).
class WFillScrollView extends StatelessWidget {
  const WFillScrollView({required this.child, this.padding = EdgeInsets.zero, super.key});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(padding: padding, child: child),
        ),
      ],
    );
  }
}
