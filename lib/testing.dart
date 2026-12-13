/// Size tests for a project's screens. Import from tests only.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// spec: AR-TST-01

/// Current phones, and one turned sideways.
const List<Size> phoneSizes = [
  Size(360, 780),
  Size(390, 844),
  Size(412, 915),
  Size(844, 390),
];

/// Unfolded foldables and tablets, both ways up.
const List<Size> largeSizes = [
  Size(802, 802),
  Size(1024, 768),
  Size(768, 1024),
  Size(1024, 640),
  Size(640, 1024),
  Size(1280, 800),
  Size(800, 1280),
];

const List<Size> adaptiveSizes = [...phoneSizes, ...largeSizes];

/// Pumps [build] afresh at every size and fails once, naming every size that
/// threw, an overflow included. It sees the first frame, so give the screen
/// its data up front.
// spec: AR-TST-02
Future<void> sweepSizes(
  WidgetTester tester,
  Widget Function() build, {
  List<Size> sizes = adaptiveSizes,
}) async {
  _restoreLater(tester);
  final failures = <String>[];
  for (final size in sizes) {
    // An empty tree first: state starts over, and an overflow, which Flutter
    // reports once per render object, is reported again.
    await tester.pumpWidget(const _Blank());
    _resize(tester, size);
    await tester.pumpWidget(build());
    await tester.pump();
    final Object? error = tester.takeException();
    if (error != null) {
      failures.add('  ${_name(size)}: ${'$error'.split('\n').first}');
    }
  }
  if (failures.isNotEmpty) {
    fail('Layout errors at ${failures.length} of ${sizes.length} sizes:\n'
        '${failures.join('\n')}');
  }
}

/// Types into [field] and scrolls [scrollable] at [from], resizes to [to], and
/// fails if either was lost. [field] is a text field or anything holding one.
// spec: AR-TST-03
Future<void> expectSurvivesResize(
  WidgetTester tester, {
  required Widget app,
  required Finder field,
  Finder? scrollable,
  Size from = const Size(390, 844),
  Size to = const Size(1024, 768),
}) async {
  const typed = 'adaptive_ready';
  _restoreLater(tester);
  _resize(tester, from);
  await tester.pumpWidget(app);
  await tester.pump();
  await tester.enterText(field, typed);
  await tester.pump();

  ScrollPosition position() => tester
      .state<ScrollableState>(find
          .descendant(
            of: scrollable!,
            matching: find.byType(Scrollable),
            matchRoot: true,
          )
          .first)
      .position;

  var offset = 0.0;
  if (scrollable != null) {
    final start = position();
    if (start.maxScrollExtent <= 0) {
      fail('There is nothing to scroll at ${_name(from)}: '
          'give the screen more content.');
    }
    start.jumpTo(math.min(100, start.maxScrollExtent));
    await tester.pump();
    offset = start.pixels;
  }

  _resize(tester, to);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));

  if (scrollable != null) {
    final end = position();
    // Less content may be left to scroll at the new size.
    final expected = math.min(offset, end.maxScrollExtent);
    if ((end.pixels - expected).abs() > 0.5) {
      fail('The scroll position was lost from ${_name(from)} to ${_name(to)}: '
          '$offset became ${end.pixels}.');
    }
    // Back to the top, where a lazy list builds the field again.
    end.jumpTo(0);
    await tester.pump();
  }

  final editable = find.descendant(
    of: field,
    matching: find.byType(EditableText),
    matchRoot: true,
  );
  final reason = 'The typed text was lost from ${_name(from)} to ${_name(to)}';
  expect(editable, findsOneWidget, reason: reason);
  expect(
    tester.widget<EditableText>(editable).controller.text,
    typed,
    reason: reason,
  );
}

void _resize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
}

void _restoreLater(WidgetTester tester) {
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

String _name(Size size) => '${size.width.round()}x${size.height.round()}';

class _Blank extends StatelessWidget {
  const _Blank();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
