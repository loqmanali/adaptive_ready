# adaptive_ready

Large-screen and foldable readiness for Flutter projects:

- a **checker** that reports what stands between a project and the rules of
  Google Play and the App Store (it only reads),
- **layout parts** you add one at a time, which leave a phone screen as it was,
- **size tests** that prove it.

## Install

```yaml
dependencies:
  adaptive_ready:
    git:
      url: https://github.com/loqmanali/adaptive_ready.git
      ref: <commit>
```

For the checker and the size tests alone, `dev_dependencies` is enough. Needs
Dart 3.5 and Flutter 3.24 or later. No third-party dependencies.

## Adopt in order

1. Run your tests, and note what already fails.
2. Run the checker.
3. Add one part.
4. Run your tests again, then repeat from 3.

Nothing is on by default. [`example/`](example/) shows every part, with its own
size tests.

## Layout parts

```dart
import 'package:adaptive_ready/adaptive_ready.dart';
```

A window is **large** when it is at least 600 wide **and** 480 tall
(`isLargeWindow(context)`), so a phone turned sideways stays a phone, and the
keyboard changes nothing. When the window is not large, a part gives your widget
the rectangle it would have had without the part.

The parts are built on `widgets.dart`, so they work with any design system.
They keep one tree shape at every size: folding or resizing does not lose typed
text, focus or scroll position. The one exception: when two panes close to one and
a detail is open, the hidden list gives up focus.

### Side rail

As the Scaffold's body. You keep your own bar and hide it in a large window.

```dart
Scaffold(
  bottomNavigationBar: isLargeWindow(context) ? null : myBottomBar,
  body: AdaptiveSideRail(rail: myRail, child: currentPage),
)
```

The rail gives its own width and handles its own safe area.

### Content width

Centres the content and caps it at 720. Put it inside the scroll view, so the
margins still scroll.

```dart
SingleChildScrollView(child: ContentWidth(child: myForm))
```

### List and detail

```dart
TwoPane(
  list: myList,
  detail: selected == null ? null : MyDetail(key: ValueKey(selected)),
  placeholder: const Center(child: Text('Pick one')),
)
```

Both show side by side in a large window where the widget is at least 600 wide,
split at the hinge or fold if there is one. Otherwise the detail covers the
list, which keeps its state. Back is yours: close the detail with a `PopScope`,
as the example does.

It assumes it reaches the window's end edge when it looks for a hinge.

### Orientation

Once, at the top of the app, in place of your own `setPreferredOrientations`:

```dart
OrientationPolicy(child: MyApp())
```

A phone stays upright (or takes the list you give as `phone`); a display whose
short side is 600 or more turns every way, also after a foldable opens. It reads
the display, not the window, so split screen on a tablet stays free.

### Where not to use them

The rail, the width cap and the two panes measure their space with a
`LayoutBuilder`, so they cannot sit under `IntrinsicWidth` or `IntrinsicHeight`
(an `AlertDialog`'s content is one).

## Size tests

```dart
import 'package:adaptive_ready/testing.dart';

testWidgets('orders fits every size', (tester) async {
  await sweepSizes(tester, () => const OrdersApp());
});

testWidgets('orders survives an unfold', (tester) async {
  await expectSurvivesResize(
    tester,
    app: const OrdersApp(),
    field: find.byType(TextField),
    scrollable: find.byType(ListView),
  );
});
```

`sweepSizes` pumps phones (360x780, 390x844, 412x915, 844x390) and large
windows (`largeSizes`), and names every size that threw. `expectSurvivesResize`
types, scrolls, resizes (390x844 to 1024x768 unless you say) and checks that
both are still there; swap `from` and `to` to test folding.

The sweep sees the first frame, so give the screen its data up front. Neither
simulates a keyboard, safe areas or a hinge.

## design_scale beside it (optional)

[design_scale](https://github.com/loqmanali/design_scale) scales a whole design
to the window. It is a separate choice; nothing here needs it.

```yaml
dependencies:
  design_scale:
    git:
      url: https://github.com/loqmanali/design_scale.git
      ref: <commit>
```

```dart
MaterialApp(
  builder: (context, child) => DesignScale(
    referenceSize: const Size(375, 812),
    limits: const ScaleLimits(min: 0.9),
    child: child ?? const SizedBox.shrink(),
  ),
)
```

Keep a lower limit. `design_scale` changes `MediaQuery.size` to the design's
units, and "large" is judged on that. With no limit a phone turned sideways
(844x390) is scaled to 0.48, reads as about 1757x812 and gets the large layout.
Run your size tests on the whole app after adding it.

## Check by hand after adopting

- Fold, unfold and rotate a real device while typing.
- In a right-to-left language the rail and the list are on the right.
- A tablet in a narrow split screen shows the phone layout.

# Checker

## Run

    dart run adaptive_ready:check [--strict] [project dir]

The project dir defaults to the current one.

| exit code | meaning |
|---|---|
| 0 | no failing rule is in force |
| 1 | a failing rule is in force; with `--strict`, also one that is not yet |
| 2 | nothing was checked: not a Flutter project, or bad arguments |

Warnings, information and "not checked" never change the exit code. Read the
report, not only the code: exit 0 does not mean everything was checked.

## Rules

Each finding prints its source. "From" is the date the rule applies from, as read
on 2026-12-13.

| id | severity | from | reports |
|---|---|---|---|
| `android.target-sdk-36` | fail | 2026-08-31 | `targetSdk` below 36 |
| `android.target-sdk-37` | fail | 2027-08-01 | `targetSdk` below 37 |
| `android.orientation-lock` | warn | 2027-04-01 | an activity locked to an orientation |
| `android.not-resizeable` | warn | 2027-04-01 | `resizeableActivity="false"` |
| `android.max-aspect-ratio` | warn | 2027-04-01 | `maxAspectRatio` or `android.max_aspect` |
| `android.resizability-opt-out` | fail | 2027-04-01 | the restricted-resizability opt-out |
| `android.config-changes` | fail | 2027-04-01 | the main activity does not handle size and layout changes |
| `ios.no-scene-manifest` | fail | 2027-04-01 | no `UIApplicationSceneManifest` |
| `ios.no-launch-screen` | fail | 2027-04-01 | no launch screen (27 SDK builds are already rejected) |
| `ios.requires-full-screen` | warn | 2027-04-01 | `UIRequiresFullScreen` is true |
| `ios.ipad-orientations` | warn | 2027-04-01 | iPad does not get all four orientations |
| `ios.iphone-only` | info | - | the app is not built for iPad (a product choice) |
| `dart.orientation-lock` | warn | 2027-04-01 | `setPreferredOrientations` with no screen-size condition in the file |

`android.not-checked`, `ios.not-checked` and `dart.not-checked` mean a file or
value could not be read. It is never counted as passing.

## Check by hand

Printed after every report, because files cannot prove these:

- The camera preview keeps its shape when the window is resized, turned or folded.
- The app resumes correctly in multi-window and split screen.
- Every screen works with a keyboard.
- Lists and buttons work with a mouse or trackpad.
- Input fields work with a stylus.
- The App Store build is made with the 27 SDK or later.
- The store listings have large-screen screenshots (Play: 3 foldable and 2 phone).

## What it cannot see

It reads text files. It does not build or run the app, and it does not judge
layouts.

- Android: only the main manifest and `android/app/build.gradle(.kts)`. Flavor
  and plugin manifests are not read. A `targetSdk` set through a variable or a
  version catalog is reported as not checked.
- iOS: only `ios/Runner/Info.plist` (XML) and the Xcode project. `.xcconfig`
  files and `INFOPLIST_KEY_*` build settings are not read.
- Native code that locks orientation (Kotlin, Java, Swift, Objective-C).
- Dart: only `lib/`, by text. A size condition kept in another file still warns.
  One in the same file silences every call there, even if it guards something
  else. A call that restores all orientations warns like a lock. Code inside
  packages is not seen.
