import 'package:adaptive_ready/adaptive_ready.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _phone = ['DeviceOrientation.portraitUp'];
const _all = [
  'DeviceOrientation.portraitUp',
  'DeviceOrientation.landscapeLeft',
  'DeviceOrientation.portraitDown',
  'DeviceOrientation.landscapeRight',
];

/// The orientation lists sent to the platform from here on.
List<Object?> record(WidgetTester tester) {
  final calls = <Object?>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'SystemChrome.setPreferredOrientations') {
      calls.add(call.arguments);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return calls;
}

void setDisplay(WidgetTester tester, Size display, {Size? window}) {
  tester.view.devicePixelRatio = 2;
  tester.view.display.devicePixelRatio = 2;
  tester.view.display.size = display * 2;
  tester.view.physicalSize = (window ?? display) * 2;
  addTearDown(tester.view.reset);
  addTearDown(tester.view.display.reset);
}

const _app = OrientationPolicy(child: SizedBox());

void main() {
  test('a short side of 600 frees every orientation', () {
    expect(
        orientationsFor(const Size(599, 900)), [DeviceOrientation.portraitUp]);
    expect(orientationsFor(const Size(900, 600)), DeviceOrientation.values);
    expect(orientationsFor(Size.zero), [DeviceOrientation.portraitUp]);
  });

  testWidgets('a phone display asks for the phone list', (tester) async {
    setDisplay(tester, const Size(390, 844));
    final calls = record(tester);
    await tester.pumpWidget(_app);
    expect(calls, [_phone]);
  });

  testWidgets('a given phone list is used and changing it re-applies',
      (tester) async {
    setDisplay(tester, const Size(390, 844));
    final calls = record(tester);
    for (final orientation in const [
      DeviceOrientation.portraitDown,
      DeviceOrientation.portraitDown,
      DeviceOrientation.portraitUp,
    ]) {
      await tester.pumpWidget(OrientationPolicy(
        // A new list on every build, as a caller may write it.
        phone: [orientation],
        child: const SizedBox(),
      ));
    }
    expect(calls, [
      ['DeviceOrientation.portraitDown'],
      _phone,
    ]);
  });

  testWidgets('a large display asks for all four', (tester) async {
    setDisplay(tester, const Size(1024, 768));
    final calls = record(tester);
    await tester.pumpWidget(_app);
    expect(calls, [_all]);
  });

  testWidgets('unfolding re-applies once', (tester) async {
    setDisplay(tester, const Size(390, 844));
    final calls = record(tester);
    await tester.pumpWidget(_app);
    calls.clear();
    setDisplay(tester, const Size(802, 802));
    await tester.pump();
    expect(calls, [_all]);
    setDisplay(tester, const Size(390, 844));
    await tester.pump();
    expect(calls, [_all, _phone]);
  });

  testWidgets('a resize that keeps the answer calls nothing', (tester) async {
    setDisplay(tester, const Size(390, 844));
    final calls = record(tester);
    await tester.pumpWidget(_app);
    calls.clear();
    setDisplay(tester, const Size(412, 915));
    await tester.pump();
    expect(calls, isEmpty);
  });

  testWidgets('a large display in a narrow window is still free',
      (tester) async {
    setDisplay(tester, const Size(1280, 800), window: const Size(400, 800));
    final calls = record(tester);
    await tester.pumpWidget(_app);
    expect(calls, [_all]);
  });
}
