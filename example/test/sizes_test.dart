import 'package:adaptive_ready/testing.dart';
// Material from the SDK, so the example also runs on Flutter 3.24.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:adaptive_ready_example/main.dart';

void main() {
  testWidgets('the list fits every size', (tester) async {
    await sweepSizes(tester, () => const ExampleApp());
  });

  testWidgets('an open item fits every size', (tester) async {
    await sweepSizes(tester, () => const ExampleApp(item: 3));
  });

  testWidgets('the form fits every size', (tester) async {
    await sweepSizes(tester, () => const ExampleApp(tab: 1));
  });

  testWidgets('the rail replaces the bar in a large window only',
      (tester) async {
    await sweepSizes(
      tester,
      () => const ExampleApp(),
      sizes: const [Size(844, 390)],
    );
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    await sweepSizes(
      tester,
      () => const ExampleApp(),
      sizes: const [Size(802, 802)],
    );
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  for (final (from, to) in const [
    (Size(390, 844), Size(1024, 768)),
    (Size(1024, 768), Size(390, 844)),
  ]) {
    testWidgets('the search and the list survive $from to $to', (tester) async {
      await expectSurvivesResize(
        tester,
        app: const ExampleApp(),
        field: find.byType(TextField),
        scrollable: find.byType(ListView),
        from: from,
        to: to,
      );
    });

    testWidgets('the form survives $from to $to', (tester) async {
      await expectSurvivesResize(
        tester,
        app: const ExampleApp(tab: 1),
        field: find.byType(TextField).first,
        from: from,
        to: to,
      );
    });
  }
}
