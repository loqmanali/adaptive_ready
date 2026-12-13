import 'package:flutter/widgets.dart';

import 'window_class.dart';

/// Centres [child] and keeps it no wider than [maxWidth] in a large window.
// spec: AR-LIB-04, AR-LIB-07
class ContentWidth extends StatelessWidget {
  const ContentWidth({required this.child, this.maxWidth = 720, super.key});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final large = isLargeWindow(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final spare = large && constraints.hasBoundedWidth
            ? constraints.maxWidth - maxWidth
            : 0.0;
        // Always a Padding, so the tree shape never changes.
        final side = spare > 0 ? spare / 2 : 0.0;
        return Padding(
          padding: EdgeInsetsDirectional.only(start: side, end: side),
          child: child,
        );
      },
    );
  }
}
