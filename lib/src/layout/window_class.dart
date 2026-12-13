import 'package:flutter/widgets.dart';

// spec: AR-LIB-01

/// A window is large from this width and [largeMinHeight] up.
const double largeMinWidth = 600;

/// Keeps a phone turned sideways a phone.
const double largeMinHeight = 480;

/// Whether a window of [size] is large.
bool isLargeSize(Size size) =>
    size.width >= largeMinWidth && size.height >= largeMinHeight;

/// Whether the current window is large. The keyboard does not change the
/// window's size, so it does not change the answer.
bool isLargeWindow(BuildContext context) =>
    isLargeSize(MediaQuery.sizeOf(context));
