import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/core/widgets/w_fill_scroll_view.dart';

/// A page shaped like the onboarding steps: copy, a Spacer, then the button
/// that must stay reachable.
Widget _page({required double textScale, required int lines}) {
  return MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child ?? const SizedBox.shrink(),
    ),
    home: Scaffold(
      body: WFillScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            for (var i = 0; i < lines; i++) Text('line $i', style: const TextStyle(fontSize: 20)),
            const Spacer(),
            const Text('continue', key: Key('bottom')),
          ],
        ),
      ),
    ),
  );
}

ScrollPosition _position(WidgetTester tester) => tester.state<ScrollableState>(find.byType(Scrollable)).position;

/// A 360x640 phone, the size of the screen in the reported bug.
void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('content that fits fills the screen and pins the bottom child', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_page(textScale: 1, lines: 3));

    expect(_position(tester).maxScrollExtent, 0);
    expect(tester.getBottomLeft(find.byKey(const Key('bottom'))).dy, 640);
  });

  testWidgets('a large system font scrolls instead of overflowing', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_page(textScale: 2, lines: 12));

    expect(tester.takeException(), isNull);
    expect(_position(tester).maxScrollExtent, greaterThan(0));
    expect(find.byKey(const Key('bottom')).hitTestable(), findsNothing);

    await tester.drag(find.byType(Scrollable), const Offset(0, -2000));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('bottom')).hitTestable(), findsOneWidget);
  });
}
