import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'window_class.dart';

// spec: AR-LIB-02

/// What a [display] of this logical size may turn to. An unknown (empty) size
/// counts as a phone.
List<DeviceOrientation> orientationsFor(
  Size display, {
  List<DeviceOrientation> phone = const [DeviceOrientation.portraitUp],
}) =>
    display.shortestSide >= largeMinWidth ? DeviceOrientation.values : phone;

/// Holds a phone to [phone] and lets a large display turn every way, decided
/// again when a foldable opens or closes. Put one at the top of the app and
/// make no other `setPreferredOrientations` call.
class OrientationPolicy extends StatefulWidget {
  const OrientationPolicy({
    required this.child,
    this.phone = const [DeviceOrientation.portraitUp],
    super.key,
  });

  final Widget child;
  final List<DeviceOrientation> phone;

  @override
  State<OrientationPolicy> createState() => _OrientationPolicyState();
}

class _OrientationPolicyState extends State<OrientationPolicy>
    with WidgetsBindingObserver {
  String? _applied;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _apply();
  }

  @override
  void didUpdateWidget(OrientationPolicy oldWidget) {
    super.didUpdateWidget(oldWidget);
    _apply();
  }

  @override
  void didChangeMetrics() => _apply();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _apply() {
    // The display, not the window: a tablet in split screen is still large.
    final display = View.of(context).display;
    final next = orientationsFor(
      display.size / display.devicePixelRatio,
      phone: widget.phone,
    );
    if (next.join() == _applied) return;
    _applied = next.join();
    SystemChrome.setPreferredOrientations(next);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
