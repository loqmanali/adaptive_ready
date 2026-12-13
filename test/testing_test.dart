import 'package:adaptive_ready/testing.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout/support.dart';

/// A field above a list long enough to scroll at every size.
Widget _list({Key? key}) => ListView(
      key: key,
      children: [
        const SizedBox(height: 50, child: Field()),
        for (var i = 0; i < 40; i++) SizedBox(height: 100, child: Text('$i')),
      ],
    );

Widget _byWidth(Widget Function(bool wide) builder) => host(LayoutBuilder(
      builder: (context, constraints) => builder(constraints.maxWidth >= 600),
    ));

Matcher _fails(String message) => throwsA(isA<TestFailure>()
    .having((failure) => failure.message, 'message', contains(message)));

final _field = find.byType(EditableText);
final _scrollable = find.byType(ListView);

void main() {
  test('the list has every size of the spec', () {
    expect(phoneSizes, const [
      Size(360, 780),
      Size(390, 844),
      Size(412, 915),
      Size(844, 390),
    ]);
    expect(largeSizes, const [
      Size(802, 802),
      Size(1024, 768),
      Size(768, 1024),
      Size(1024, 640),
      Size(640, 1024),
      Size(1280, 800),
      Size(800, 1280),
    ]);
    expect(adaptiveSizes, [...phoneSizes, ...largeSizes]);
  });

  testWidgets('the sweep passes a fitting screen', (tester) async {
    final seen = <Size>[];
    await sweepSizes(
      tester,
      () => Builder(builder: (context) {
        seen.add(MediaQuery.sizeOf(context));
        return const SizedBox.expand();
      }),
    );
    expect(seen, adaptiveSizes);
  });

  testWidgets('the sweep names every size that overflows', (tester) async {
    Object? failure;
    try {
      await sweepSizes(
        tester,
        () => host(const Row(children: [SizedBox(width: 700, height: 10)])),
      );
    } on TestFailure catch (error) {
      failure = error.message;
    }
    for (final size in ['360x780', '390x844', '412x915', '640x1024']) {
      expect(failure, contains(size));
    }
    expect(failure, contains('overflowed'));
    expect(failure, isNot(contains('844x390')));
    expect(failure, isNot(contains('1024x768')));
  });

  testWidgets('resize check passes a screen that keeps its text and scroll',
      (tester) async {
    await expectSurvivesResize(
      tester,
      app: host(_list()),
      field: _field,
      scrollable: _scrollable,
    );
  });

  testWidgets('resize check fails a screen that rebuilds its field',
      (tester) async {
    await expectLater(
      () => expectSurvivesResize(
        tester,
        app: _byWidth((wide) =>
            wide ? const Center(child: Field()) : const Align(child: Field())),
        field: _field,
      ),
      _fails('typed text'),
    );
  });

  testWidgets('resize check fails a screen that loses its scroll',
      (tester) async {
    await expectLater(
      () => expectSurvivesResize(
        tester,
        app: _byWidth((wide) => _list(key: ValueKey(wide))),
        field: _field,
        scrollable: _scrollable,
      ),
      _fails('scroll'),
    );
  });

  testWidgets('resize check refuses a scrollable that cannot scroll',
      (tester) async {
    await expectLater(
      () => expectSurvivesResize(
        tester,
        app: host(ListView(
          children: const [SizedBox(height: 50, child: Field())],
        )),
        field: _field,
        scrollable: _scrollable,
      ),
      _fails('nothing to scroll'),
    );
  });

  testWidgets('the view is restored after', (tester) async {
    final size = tester.view.physicalSize;
    final ratio = tester.view.devicePixelRatio;
    // Tear-downs run last first, so this one sees the helpers' clean up.
    addTearDown(() {
      expect(tester.view.physicalSize, size);
      expect(tester.view.devicePixelRatio, ratio);
    });
    await sweepSizes(tester, () => const SizedBox());
    await expectSurvivesResize(tester, app: host(_list()), field: _field);
  });
}
