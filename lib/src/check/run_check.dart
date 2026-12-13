import 'dart:io';

import 'android_scan.dart';
import 'dart_scan.dart';
import 'finding.dart';
import 'ios_scan.dart';

/// A `flutter:` section or an `sdk: flutter` dependency, comments excluded.
final _usesFlutter = RegExp(
  r'''^flutter:|^[^#\n]*\bsdk:[ \t]*["']?flutter\b''',
  multiLine: true,
);

bool isFlutterProject(Directory project) {
  final pubspec = File('${project.path}/pubspec.yaml');
  return pubspec.existsSync() &&
      _usesFlutter.hasMatch(pubspec.readAsStringSync());
}

/// Everything the scanners find in [project]. Only reads. spec: AR-CHK-01
List<Finding> runCheck(Directory project) => [
      ...scanAndroid(project),
      ...scanIos(project),
      ...scanDart(project),
    ];
