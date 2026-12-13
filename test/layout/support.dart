import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shows the next pump in a window of [size] logical pixels.
void setWindow(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

Widget host(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    Directionality(textDirection: direction, child: child);

/// Loose height and tight width, as a Scaffold hands its body.
Widget asBody(Widget child) => CustomSingleChildLayout(
      delegate: _BodyDelegate(),
      child: child,
    );

class _BodyDelegate extends SingleChildLayoutDelegate {
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        minWidth: constraints.maxWidth,
        maxWidth: constraints.maxWidth,
        maxHeight: constraints.maxHeight,
      );

  @override
  bool shouldRelayout(_BodyDelegate oldDelegate) => false;
}

/// A text field that owns its text, so a rebuilt element loses it.
class Field extends StatefulWidget {
  const Field({super.key});

  @override
  State<Field> createState() => _FieldState();
}

class _FieldState extends State<Field> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EditableText(
        controller: _controller,
        focusNode: _focus,
        style: const TextStyle(fontSize: 14),
        cursorColor: const Color(0xFF000000),
        backgroundCursorColor: const Color(0xFF000000),
      );
}

EditableText editable(WidgetTester tester, [Finder? within]) =>
    tester.widget<EditableText>(within == null
        ? find.byType(EditableText)
        : find.descendant(of: within, matching: find.byType(EditableText)));
