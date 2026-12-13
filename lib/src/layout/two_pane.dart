import 'dart:ui' show DisplayFeatureType;

import 'package:flutter/widgets.dart';

import 'window_class.dart';

/// [list] beside [detail] in a large window where this widget is at least 600
/// wide. Otherwise [detail] covers the list when given, and the list keeps its
/// state underneath. Give [detail] a key per item, and handle Back yourself.
// spec: AR-LIB-05, AR-LIB-07
class TwoPane extends StatelessWidget {
  const TwoPane({
    required this.list,
    this.detail,
    this.placeholder = const SizedBox.shrink(),
    this.listWidth = 360,
    super.key,
  });

  final Widget list;
  final Widget? detail;

  /// Takes the detail side while there is no [detail].
  final Widget placeholder;

  /// Replaced by the hinge position when a hinge or fold crosses this widget.
  final double listWidth;

  @override
  Widget build(BuildContext context) {
    final large = isLargeWindow(context);
    final windowWidth = MediaQuery.sizeOf(context).width;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final features = MediaQuery.displayFeaturesOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final split =
            large && constraints.hasBoundedWidth && width >= largeMinWidth;
        var listEnd = split && listWidth < width ? listWidth : width;
        var detailStart = listEnd;
        for (final feature in split ? features : const <Never>[]) {
          final bounds = feature.bounds;
          if (feature.type == DisplayFeatureType.cutout ||
              bounds.height <= bounds.width) {
            continue;
          }
          // ponytail: assumes this widget reaches the window's end edge;
          // measure its real position if a project puts something after it.
          final start =
              rtl ? width - bounds.right : bounds.left - (windowWidth - width);
          if (start > 0 && start + bounds.width < width) {
            listEnd = start;
            detailStart = start + bounds.width;
          }
        }
        final minHeight =
            split && constraints.hasBoundedHeight ? constraints.maxHeight : 0.0;
        // Both panes are always here, so the tree shape never changes. With
        // passthrough a lone pane gets exactly the constraints this got.
        return Stack(
          fit: StackFit.passthrough,
          children: [
            _Pane(
              start: 0,
              end: split ? width - listEnd : 0,
              minHeight: minHeight,
              hidden: !split && detail != null,
              dropStart: false,
              dropEnd: split,
              child: list,
            ),
            _Pane(
              start: split ? detailStart : 0,
              end: 0,
              minHeight: minHeight,
              hidden: !split && detail == null,
              dropStart: split,
              dropEnd: false,
              child: detail ?? (split ? placeholder : const SizedBox.shrink()),
            ),
          ],
        );
      },
    );
  }
}

class _Pane extends StatelessWidget {
  const _Pane({
    required this.start,
    required this.end,
    required this.minHeight,
    required this.hidden,
    required this.dropStart,
    required this.dropEnd,
    required this.child,
  });

  final double start;
  final double end;
  final double minHeight;
  final bool hidden;

  /// Whether the other pane covers this side's safe area.
  final bool dropStart;
  final bool dropEnd;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      padding: EdgeInsetsDirectional.only(start: start, end: end),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Offstage(
          offstage: hidden,
          child: TickerMode(
            enabled: !hidden,
            child: ExcludeFocus(
              excluding: hidden,
              // Keeps a route in this pane from blocking the semantics of
              // the other pane and of what is outside.
              child: Semantics(
                container: true,
                child: MediaQuery.removePadding(
                  context: context,
                  removeLeft: rtl ? dropEnd : dropStart,
                  removeRight: rtl ? dropStart : dropEnd,
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
