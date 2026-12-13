/// Every rule the checker applies, with its date and source. spec: AR-CHK-02
library;

import 'finding.dart';

final _april2027 = DateTime(2027, 4, 1);

const _tier3 =
    'https://developer.android.com/docs/quality-guidelines/adaptive-app-quality/tier-3';

// Android. spec: AR-CHK-04

final androidTargetSdk36 = Rule(
  id: 'android.target-sdk-36',
  severity: Severity.fail,
  message: 'Google Play requires targetSdk 36 or higher.',
  source:
      'https://support.google.com/googleplay/android-developer/answer/11926878',
  effective: DateTime(2026, 8, 31),
);

final androidTargetSdk37 = Rule(
  id: 'android.target-sdk-37',
  severity: Severity.fail,
  message: 'Google Play will require targetSdk 37 or higher.',
  source:
      'https://developer.android.com/blog/posts/google-play-adaptive-quality-standards',
  effective: DateTime(2027, 8, 1),
);

final androidOrientationLock = Rule(
  id: 'android.orientation-lock',
  severity: Severity.warn,
  message: 'An activity is locked to an orientation.',
  source: _tier3,
  effective: _april2027,
);

final androidNotResizeable = Rule(
  id: 'android.not-resizeable',
  severity: Severity.warn,
  message: 'resizeableActivity="false" keeps the app from being resized.',
  source: _tier3,
  effective: _april2027,
);

final androidMaxAspectRatio = Rule(
  id: 'android.max-aspect-ratio',
  severity: Severity.warn,
  message: 'A maximum aspect ratio letterboxes the app on large screens.',
  source: _tier3,
  effective: _april2027,
);

final androidResizabilityOptOut = Rule(
  id: 'android.resizability-opt-out',
  severity: Severity.fail,
  message: 'The app opts out of large-screen resizability.',
  source: _tier3,
  effective: _april2027,
);

final androidConfigChanges = Rule(
  id: 'android.config-changes',
  severity: Severity.fail,
  message: 'The main activity is recreated on some size or layout changes.',
  source: _tier3,
  effective: _april2027,
);

/// spec: AR-CHK-08
const androidNotChecked = Rule(
  id: 'android.not-checked',
  severity: Severity.notChecked,
  message: 'This could not be read, so it was not checked.',
  source: _tier3,
);

// iOS. spec: AR-CHK-05

final iosNoSceneManifest = Rule(
  id: 'ios.no-scene-manifest',
  severity: Severity.fail,
  message: 'No scene manifest: an app built with the 27 SDK does not launch '
      'without the scene life cycle.',
  source:
      'https://developer.apple.com/documentation/technotes/tn3187-migrating-to-the-uikit-scene-based-life-cycle',
  effective: _april2027,
);

final iosNoLaunchScreen = Rule(
  id: 'ios.no-launch-screen',
  severity: Severity.fail,
  message: 'No launch screen. Apps built with the 27 SDK without one are '
      'already rejected.',
  source:
      'https://developer.apple.com/documentation/ios-ipados-release-notes/ios-ipados-27-release-notes',
  effective: _april2027,
);

const _tn3192 =
    'https://developer.apple.com/documentation/technotes/tn3192-migrating-your-app-from-the-deprecated-uirequiresfullscreen-key';

final iosRequiresFullScreen = Rule(
  id: 'ios.requires-full-screen',
  severity: Severity.warn,
  message: 'UIRequiresFullScreen no longer stops resizing with the 27 SDK.',
  source: _tn3192,
  effective: _april2027,
);

final iosIpadOrientations = Rule(
  id: 'ios.ipad-orientations',
  severity: Severity.warn,
  message: 'iPad does not get all four orientations.',
  source: _tn3192,
  effective: _april2027,
);

const iosIphoneOnly = Rule(
  id: 'ios.iphone-only',
  severity: Severity.info,
  message: 'The app is built for iPhone only. This is a product choice.',
  source:
      'https://developer.apple.com/design/human-interface-guidelines/designing-for-ipados',
);

/// spec: AR-CHK-08
const iosNotChecked = Rule(
  id: 'ios.not-checked',
  severity: Severity.notChecked,
  message: 'This could not be read, so it was not checked.',
  source: _tn3192,
);

// Dart. spec: AR-CHK-06

const _largeScreens =
    'https://docs.flutter.dev/ui/adaptive-responsive/large-screens';

final dartOrientationLock = Rule(
  id: 'dart.orientation-lock',
  severity: Severity.warn,
  message: 'Orientations are set and this file checks no screen size. A '
      'condition held in another file cannot be seen.',
  source: _largeScreens,
  effective: _april2027,
);

/// spec: AR-CHK-08
const dartNotChecked = Rule(
  id: 'dart.not-checked',
  severity: Severity.notChecked,
  message: 'This could not be read, so it was not checked.',
  source: _largeScreens,
);
