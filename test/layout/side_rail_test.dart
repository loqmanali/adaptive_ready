import 'package:adaptive_ready/adaptive_ready.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _rail = SizedBox(key: Key('rail'), width: 72);
const _child = Key('child');

// Shrink-wraps under loose constraints, so a forced height would show.
const _content = SizedBox(key: _child, width: 100, height: 40);

Widget _screen(Widget child) =>
    host(asBody(AdaptiveSideRail(rail: _rail, child: child)));

void main() {
  for (final size in const [Size(360, 780), Size(844, 390)]) {
    for (final direction in TextDirection.values) {
      testWidgets('compact: same rect as without the part $size $direction',
          (tester) async {
        setWindow(tester, size);
        await tester.pumpWidget(host(asBody(_content), direction: direction));
        final bare = tester.getRect(find.byKey(_child));
        await tester.pumpWidget(host(
          asBody(const AdaptiveSideRail(rail: _rail, child: _content)),
          direction: direction,
        ));
        expect(tester.getRect(find.byKey(_child)), bare);
        expect(find.byKey(const Key('rail')), findsNothing);
      });
    }
  }

  testWidgets('compact: tight and loose constraints pass through',
      (tester) async {
    setWindow(tester, const Size(360, 780));
    for (final constraints in const [
      BoxConstraints.tightFor(width: 300, height: 200),
      BoxConstraints(maxWidth: 300, maxHeight: 200),
      BoxConstraints(minWidth: 50, minHeight: 60, maxWidth: 300),
    ]) {
      BoxConstraints? seen;
      await tester.pumpWidget(host(Center(
        child: ConstrainedBox(
          constraints: constraints,
          child: AdaptiveSideRail(
            rail: _rail,
            child: LayoutBuilder(builder: (context, c) {
              seen = c;
              return const SizedBox();
            }),
          ),
        ),
      )));
      expect(
        seen,
        constraints.enforce(BoxConstraints.loose(const Size(360, 780))),
      );
    }
  });

  testWidgets('large: the rail is at the start side', (tester) async {
    setWindow(tester, const Size(1024, 768));
    await tester.pumpWidget(_screen(_content));
    expect(tester.getRect(find.byKey(const Key('rail'))),
        const Rect.fromLTWH(0, 0, 72, 768));
    expect(tester.getRect(find.byKey(_child)),
        const Rect.fromLTWH(72, 0, 952, 768));

    await tester.pumpWidget(host(
      asBody(const AdaptiveSideRail(rail: _rail, child: _content)),
      direction: TextDirection.rtl,
    ));
    expect(tester.getRect(find.byKey(const Key('rail'))),
        const Rect.fromLTWH(952, 0, 72, 768));
    expect(tester.getRect(find.byKey(_child)),
        const Rect.fromLTWH(0, 0, 952, 768));
  });

  testWidgets('large: only the start safe area is removed', (tester) async {
    setWindow(tester, const Size(1024, 768));
    tester.view.padding = const FakeViewPadding(left: 30, right: 20);
    for (final direction in TextDirection.values) {
      late EdgeInsets padding;
      await tester.pumpWidget(host(
        AdaptiveSideRail(
          rail: _rail,
          child: Builder(builder: (context) {
            padding = MediaQuery.paddingOf(context);
            return const SizedBox();
          }),
        ),
        direction: direction,
      ));
      expect(
        padding,
        direction == TextDirection.ltr
            ? const EdgeInsets.only(right: 20)
            : const EdgeInsets.only(left: 30),
      );
    }
  });

  testWidgets('typed text survives a resize across 600', (tester) async {
    setWindow(tester, const Size(390, 844));
    await tester.pumpWidget(_screen(const Field()));
    await tester.enterText(find.byType(EditableText), 'hello');
    for (final size in const [Size(1024, 768), Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pump();
      expect(editable(tester).controller.text, 'hello');
      expect(editable(tester).focusNode.hasFocus, isTrue);
    }
  });

  testWidgets('unbounded width does not throw', (tester) async {
    for (final size in const [Size(360, 780), Size(1024, 768)]) {
      setWindow(tester, size);
      await tester.pumpWidget(host(const SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: AdaptiveSideRail(rail: _rail, child: _content),
      )));
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byKey(_child)).width, 100);
    }
  });
}
