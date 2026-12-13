import 'package:flutter/widgets.dart';

import 'window_class.dart';

/// A Scaffold body that puts [rail] at the start side of [child] in a large
/// window. Drop the bottom bar yourself:
/// `bottomNavigationBar: isLargeWindow(context) ? null : bar`.
// spec: AR-LIB-03, AR-LIB-07
class AdaptiveSideRail extends StatelessWidget {
  const AdaptiveSideRail({required this.rail, required this.child, super.key});

  /// Shown only in a large window. It gives its own width.
  final Widget rail;
  final Widget child;

  static const _childKey = ValueKey('adaptive_ready.side_rail.child');

  @override
  Widget build(BuildContext context) {
    final large = isLargeWindow(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        mainAxisSize: large && constraints.hasBoundedWidth
            ? MainAxisSize.max
            : MainAxisSize.min,
        crossAxisAlignment: large && constraints.hasBoundedHeight
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.start,
        children: [
          if (large) rail,
          Flexible(
            key: _childKey,
            fit: large && constraints.hasBoundedWidth
                ? FlexFit.tight
                : FlexFit.loose,
            // Hands back the minimums a Row drops, so that without the rail
            // the child gets exactly the constraints this widget got.
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: constraints.minWidth,
                minHeight: constraints.minHeight,
              ),
              // A route in the child blocks the semantics of all painted
              // before it. The container stops that here, short of the rail.
              child: Semantics(
                container: true,
                // The rail already covers the start safe area.
                child: MediaQuery.removePadding(
                  context: context,
                  removeLeft: large && !rtl,
                  removeRight: large && rtl,
                  child: child,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
