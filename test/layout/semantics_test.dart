import 'package:adaptive_ready/adaptive_ready.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

// spec: AR-LIB-03, AR-LIB-05

PageRoute<T> _route<T>(RouteSettings settings, WidgetBuilder builder) =>
    PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, _, __) => builder(context),
    );

/// A nested navigator, as a shell route builds one. Its route has a modal
/// barrier, which blocks the semantics of what was painted before it.
Widget _navigator(String label) => Navigator(
      onGenerateRoute: (settings) =>
          _route<void>(settings, (_) => Center(child: Text(label))),
    );

/// [screen] as the only page of an app, so there is a root navigator.
Widget _app(Widget screen, TextDirection direction) => WidgetsApp(
      color: const Color(0xFF000000),
      builder: (context, child) =>
          Directionality(textDirection: direction, child: child!),
      onGenerateRoute: (settings) => _route<void>(settings, (_) => screen),
    );

/// A screen with something painted before [body], as a header would be.
Widget _underHeader(Widget body) => Column(
      children: [const Text('header'), Expanded(child: body)],
    );

/// The [labels] that a screen reader can reach.
List<String> _reachable(List<String> labels) => [
      for (final label in labels)
        if (find.semantics.byLabel(label).evaluate().isNotEmpty) label,
    ];

void main() {
  final screens = <String, (Widget, List<String>)>{
    'side rail, navigator in the child': (
      AdaptiveSideRail(rail: const Text('rail'), child: _navigator('page')),
      ['rail', 'page'],
    ),
    'two panes, navigator in the detail': (
      TwoPane(list: const Text('list'), detail: _navigator('detail')),
      ['list', 'detail'],
    ),
    'two panes, navigator in the placeholder': (
      TwoPane(list: const Text('list'), placeholder: _navigator('empty')),
      ['list', 'empty'],
    ),
    'two panes, navigator in the list': (
      TwoPane(list: _navigator('list'), detail: const Text('detail')),
      ['list', 'detail'],
    ),
  };

  for (final MapEntry(key: name, value: (screen, labels)) in screens.entries) {
    for (final direction in TextDirection.values) {
      testWidgets('$name: all reachable $direction', (tester) async {
        final semantics = tester.ensureSemantics();
        setWindow(tester, const Size(1024, 768));
        await tester.pumpWidget(_app(_underHeader(screen), direction));
        expect(_reachable(['header', ...labels]), ['header', ...labels]);
        semantics.dispose();
      });

      testWidgets('$name: a root dialog blocks them $direction',
          (tester) async {
        final semantics = tester.ensureSemantics();
        setWindow(tester, const Size(1024, 768));
        await tester.pumpWidget(_app(_underHeader(screen), direction));
        showGeneralDialog<void>(
          context: tester.element(find.text('header')),
          pageBuilder: (_, __, ___) => const Center(child: Text('dialog')),
        );
        await tester.pumpAndSettle();
        expect(_reachable(['dialog']), ['dialog']);
        expect(_reachable(['header', ...labels]), isEmpty);
        semantics.dispose();
      });
    }
  }
}
