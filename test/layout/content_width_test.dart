import 'package:adaptive_ready/adaptive_ready.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _child = Key('child');
const _content = SizedBox(key: _child, height: 40);

void main() {
  for (final size in const [Size(360, 780), Size(844, 390)]) {
    testWidgets('compact: same rect as without the part $size', (tester) async {
      setWindow(tester, size);
      await tester.pumpWidget(host(asBody(_content)));
      final bare = tester.getRect(find.byKey(_child));
      await tester
          .pumpWidget(host(asBody(const ContentWidth(child: _content))));
      expect(tester.getRect(find.byKey(_child)), bare);
    });
  }

  testWidgets('the cap is 720 and centred at 1280 wide', (tester) async {
    setWindow(tester, const Size(1280, 800));
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(host(
        asBody(const ContentWidth(child: _content)),
        direction: direction,
      ));
      expect(tester.getRect(find.byKey(_child)),
          const Rect.fromLTWH(280, 0, 720, 40));
    }
  });

  testWidgets('large but narrower than the cap is untouched', (tester) async {
    setWindow(tester, const Size(640, 1024));
    await tester.pumpWidget(host(asBody(const ContentWidth(child: _content))));
    expect(
        tester.getRect(find.byKey(_child)), const Rect.fromLTWH(0, 0, 640, 40));
  });

  testWidgets('typed text survives a resize across 600', (tester) async {
    setWindow(tester, const Size(390, 844));
    await tester.pumpWidget(host(asBody(const ContentWidth(child: Field()))));
    await tester.enterText(find.byType(EditableText), 'hello');
    for (final size in const [Size(1024, 768), Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pump();
      expect(editable(tester).controller.text, 'hello');
      expect(editable(tester).focusNode.hasFocus, isTrue);
    }
  });

  testWidgets('unbounded width does not throw', (tester) async {
    setWindow(tester, const Size(1280, 800));
    await tester.pumpWidget(host(const SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ContentWidth(child: SizedBox(key: _child, width: 900)),
    )));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byKey(_child)).width, 900);
  });
}
