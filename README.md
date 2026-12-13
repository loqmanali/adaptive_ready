# adaptive_ready

Reports what stands between a Flutter project and the large-screen and foldable
rules of Google Play and the App Store. It only reads the project.

## Install

```yaml
dev_dependencies:
  adaptive_ready:
    git:
      url: https://github.com/loqmanali/adaptive_ready.git
      ref: <commit>
```

Needs Dart 3.5 and Flutter 3.24 or later. No third-party dependencies.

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
