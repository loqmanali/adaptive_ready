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
