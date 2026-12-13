import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _pubspec = '''
name: fixture
dependencies:
  flutter:
    sdk: flutter
''';

/// A temp Flutter project holding [files] (path to content), deleted after the
/// test. A `pubspec.yaml` in [files] replaces the default one.
Directory fixtureProject(Map<String, String> files) {
  final root = Directory.systemTemp.createTempSync('adaptive_ready_');
  addTearDown(() => root.deleteSync(recursive: true));
  for (final MapEntry(:key, :value) in {
    'pubspec.yaml': _pubspec,
    ...files,
  }.entries) {
    File('${root.path}/$key')
      ..createSync(recursive: true)
      ..writeAsStringSync(value);
  }
  return root;
}
