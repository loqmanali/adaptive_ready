import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:adaptive_ready/adaptive_ready.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _list = Key('list');
const _detail = Key('detail');
const _listBox = SizedBox.expand(key: _list);
const _detailBox = SizedBox.expand(key: _detail);

Widget _scrolling() => ListView.builder(
      key: _list,
      itemExtent: 100,
      itemCount: 50,
      itemBuilder: (context, index) => Text('$index'),
    );

double _offset(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.byType(Scrollable, skipOffstage: false).first,
    )
    .position
    .pixels;

void main() {
  testWidgets('compact shows the list at full size', (tester) async {
    for (final size in const [Size(360, 780), Size(844, 390)]) {
      setWindow(tester, size);
      for (final content in const <Widget>[
        _listBox,
        // Shrink-wraps under loose constraints.
        SizedBox(key: _list, width: 100, height: 40),
      ]) {
        await tester.pumpWidget(host(asBody(content)));
        final bare = tester.getRect(find.byKey(_list));
        await tester.pumpWidget(
          host(asBody(TwoPane(list: content, placeholder: _detailBox))),
        );
        expect(tester.getRect(find.byKey(_list)), bare);
        expect(find.byKey(_detail), findsNothing);
      }
    }
  });

  testWidgets('compact: a detail has the same rect as on its own',
      (tester) async {
    setWindow(tester, const Size(360, 780));
    const content = SizedBox(key: _detail, width: 100, height: 40);
    await tester.pumpWidget(host(asBody(content)));
    final bare = tester.getRect(find.byKey(_detail));
    await tester.pumpWidget(
      host(asBody(const TwoPane(list: _listBox, detail: content))),
    );
    expect(tester.getRect(find.byKey(_detail)), bare);
  });

  testWidgets(
      'compact with a detail shows only the detail and keeps the list scroll',
      (tester) async {
    setWindow(tester, const Size(360, 780));
    await tester.pumpWidget(host(TwoPane(list: _scrolling())));
    await tester.drag(find.byKey(_list), const Offset(0, -700));
    await tester.pump();
    final offset = _offset(tester);
    expect(offset, greaterThan(0));

    await tester
        .pumpWidget(host(TwoPane(list: _scrolling(), detail: _detailBox)));
    expect(find.byKey(_list), findsNothing);
    expect(
      tester.getRect(find.byKey(_detail)),
      const Rect.fromLTWH(0, 0, 360, 780),
    );

    await tester.pumpWidget(host(TwoPane(list: _scrolling())));
    expect(_offset(tester), offset);
  });

  testWidgets('large shows both, list at the start side', (tester) async {
    setWindow(tester, const Size(1024, 768));
    await tester.pumpWidget(
      host(asBody(const TwoPane(list: _listBox, detail: _detailBox))),
    );
    expect(
        tester.getRect(find.byKey(_list)), const Rect.fromLTWH(0, 0, 360, 768));
    expect(tester.getRect(find.byKey(_detail)),
        const Rect.fromLTWH(360, 0, 664, 768));

    await tester.pumpWidget(host(
      asBody(const TwoPane(list: _listBox, detail: _detailBox)),
      direction: TextDirection.rtl,
    ));
    expect(tester.getRect(find.byKey(_list)),
        const Rect.fromLTWH(664, 0, 360, 768));
    expect(tester.getRect(find.byKey(_detail)),
        const Rect.fromLTWH(0, 0, 664, 768));
  });

  testWidgets('a large window shows the placeholder without a detail',
      (tester) async {
    setWindow(tester, const Size(1024, 768));
    await tester.pumpWidget(
      host(const TwoPane(list: _listBox, placeholder: _detailBox)),
    );
    expect(tester.getRect(find.byKey(_detail)),
        const Rect.fromLTWH(360, 0, 664, 768));
  });

  testWidgets('a pane under 600 wide stays single in a large window',
      (tester) async {
    setWindow(tester, const Size(1024, 768));
    await tester.pumpWidget(host(const Center(
      child: SizedBox(
        width: 599,
        child: TwoPane(list: _listBox, detail: _detailBox),
      ),
    )));
    expect(find.byKey(_list), findsNothing);
    expect(tester.getSize(find.byKey(_detail)).width, 599);
  });

  testWidgets('the split follows a hinge', (tester) async {
    // A 48 wide hinge in the middle, and a 72 wide rail before the pane.
    setWindow(tester, const Size(1024, 768));
    const hinge = DisplayFeature(
      bounds: Rect.fromLTWH(488, 0, 48, 768),
      type: DisplayFeatureType.hinge,
      state: DisplayFeatureState.postureFlat,
    );
    tester.view.displayFeatures = const [hinge];
    const screen = AdaptiveSideRail(
      rail: SizedBox(width: 72),
      child: TwoPane(list: _listBox, detail: _detailBox),
    );

    await tester.pumpWidget(host(screen));
    expect(tester.getRect(find.byKey(_list)),
        const Rect.fromLTRB(72, 0, 488, 768));
    expect(tester.getRect(find.byKey(_detail)),
        const Rect.fromLTRB(536, 0, 1024, 768));

    await tester.pumpWidget(host(screen, direction: TextDirection.rtl));
    expect(tester.getRect(find.byKey(_list)),
        const Rect.fromLTRB(536, 0, 952, 768));
    expect(tester.getRect(find.byKey(_detail)),
        const Rect.fromLTRB(0, 0, 488, 768));
  });

  testWidgets('a flat fold splits, a cutout or a level hinge does not',
      (tester) async {
    setWindow(tester, const Size(1024, 768));
    Future<double> listWidth(Rect bounds, DisplayFeatureType type) async {
      tester.view.displayFeatures = [
        DisplayFeature(
          bounds: bounds,
          type: type,
          state: DisplayFeatureState.unknown,
        ),
      ];
      await tester.pumpWidget(
        host(const TwoPane(list: _listBox, detail: _detailBox)),
      );
      return tester.getSize(find.byKey(_list)).width;
    }

    const vertical = Rect.fromLTWH(512, 0, 0, 768);
    expect(await listWidth(vertical, DisplayFeatureType.fold), 512);
    expect(await listWidth(vertical, DisplayFeatureType.cutout), 360);
    expect(
      await listWidth(
        const Rect.fromLTWH(0, 384, 1024, 0),
        DisplayFeatureType.fold,
      ),
      360,
    );
  });

  testWidgets('each pane drops the safe area on its inner edge',
      (tester) async {
    setWindow(tester, const Size(1024, 768));
    tester.view.padding = const FakeViewPadding(left: 30, right: 20);
    final padding = <String, EdgeInsets>{};
    Widget probe(String name) => Builder(builder: (context) {
          padding[name] = MediaQuery.paddingOf(context);
          return const SizedBox.expand();
        });
    await tester.pumpWidget(
      host(TwoPane(list: probe('list'), detail: probe('detail'))),
    );
    expect(padding['list'], const EdgeInsets.only(left: 30));
    expect(padding['detail'], const EdgeInsets.only(right: 20));
  });

  testWidgets('opening and closing the window keeps both panes\' text',
      (tester) async {
    setWindow(tester, const Size(390, 844));
    const list = Key('l');
    const detail = Key('d');
    const screen = TwoPane(
      list: Field(key: list),
      detail: Field(key: detail),
    );
    Finder inside(Key key) => find.descendant(
          of: find.byKey(key, skipOffstage: false),
          matching: find.byType(EditableText, skipOffstage: false),
          skipOffstage: false,
        );
    String text(Key key) =>
        tester.widget<EditableText>(inside(key)).controller.text;

    await tester.pumpWidget(host(screen));
    await tester.enterText(find.byType(EditableText), 'detail text');
    tester.view.physicalSize = const Size(1024, 768);
    await tester.pump();
    expect(
        tester.widget<EditableText>(inside(detail)).focusNode.hasFocus, isTrue);
    await tester.enterText(inside(list), 'list text');

    for (final size in const [Size(390, 844), Size(1024, 768)]) {
      tester.view.physicalSize = size;
      await tester.pump();
      expect(text(list), 'list text');
      expect(text(detail), 'detail text');
    }
  });

  testWidgets('a hidden list cannot hold the focus', (tester) async {
    setWindow(tester, const Size(1024, 768));
    await tester.pumpWidget(
      host(const TwoPane(list: Field(), detail: _detailBox)),
    );
    await tester.showKeyboard(find.byType(EditableText));
    final focus = editable(tester).focusNode;
    expect(focus.hasFocus, isTrue);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();
    await tester.pump();
    expect(focus.hasFocus, isFalse);
  });

  testWidgets('unbounded width does not throw', (tester) async {
    setWindow(tester, const Size(1024, 768));
    await tester.pumpWidget(host(const SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: TwoPane(list: SizedBox(key: _list, width: 100, height: 40)),
    )));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byKey(_list)), const Size(100, 768));
  });
}
