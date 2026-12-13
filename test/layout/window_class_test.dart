import 'package:adaptive_ready/adaptive_ready.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  test('large needs both sides', () {
    expect(isLargeSize(const Size(844, 390)), isFalse);
    expect(isLargeSize(const Size(600, 480)), isTrue);
    expect(isLargeSize(const Size(599, 900)), isFalse);
    expect(isLargeSize(const Size(802, 802)), isTrue);
  });

  testWidgets('a keyboard inset does not change the class', (tester) async {
    setWindow(tester, const Size(800, 600));
    addTearDown(tester.view.resetViewInsets);
    final seen = <bool>[];
    await tester.pumpWidget(Builder(builder: (context) {
      seen.add(isLargeWindow(context));
      return const SizedBox.expand();
    }));
    tester.view.viewInsets = const FakeViewPadding(bottom: 500);
    await tester.pump();
    expect(seen, everyElement(isTrue));
  });
}
