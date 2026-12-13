---
name: adaptive-ready
description: Large-screen, tablet, iPad and foldable readiness for Flutter projects with the adaptive_ready package. Use BEFORE writing or changing a Flutter screen, when asked about tablets, iPad, foldables, landscape, split screen, orientation locks or the Play and App Store large-screen rules, and when a layout stretches or overflows on a wide window.
---

# adaptive-ready

Package: https://github.com/loqmanali/adaptive_ready (the README is the guide).
If the project does not depend on it, propose adding it, pinned to a commit; do
not add it unasked.

## 1. Measure

    dart run adaptive_ready:check [project dir]

It only reads. Report the findings and the "not checked" lines as printed.

## 2. Before writing a screen, choose the part

<!-- spec: AR-SKL-01 -->

| The screen | Use |
|---|---|
| the app's shell with a bottom bar | `AdaptiveSideRail` as the Scaffold body; `bottomNavigationBar: isLargeWindow(context) ? null : bar` |
| a form, article, settings or any single column | `ContentWidth`, inside the scroll view |
| a list that opens items | `TwoPane`, with a key per detail and a `PopScope` for Back |
| the app's startup | one `OrientationPolicy`; no other `setPreferredOrientations` |

A project that already has its own shell or width cap keeps it.

## 3. Rules

- Lay out from the available width, never from the device type or the
  orientation. No `isTablet`, no `Platform` checks, no `OrientationBuilder` to
  choose a layout.
- Keep typed input and scroll across a resize: one tree shape at every size. Do
  not return different trees for wide and narrow, or wrap a child only sometimes.
- In a window that is not large (under 600 wide or 480 tall) the screen stays as
  it was.
- `start`/`end`, never `left`/`right`.

## 4. Add the screen to the size sweep, in the same change

<!-- spec: AR-SKL-02 -->

```dart
import 'package:adaptive_ready/testing.dart';

await sweepSizes(tester, () => const MyScreenUnderTest());
await expectSurvivesResize(tester,
    app: const MyScreenUnderTest(), field: find.byType(TextField));
```

`expectSurvivesResize` applies where the screen has a text field; pass
`scrollable` when it scrolls.

## 5. Say what tests cannot show

Camera preview, multi-window resume, keyboard, mouse, stylus and a real fold are
checked by hand. Flutter does not report the fold of a foldable iPhone.
