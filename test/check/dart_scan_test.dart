import 'dart:io';

import 'package:adaptive_ready/src/check/dart_scan.dart';
import 'package:adaptive_ready/src/check/finding.dart';
import 'package:adaptive_ready/src/check/source_text.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture.dart';

const _lock = '''
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
''';

List<Finding> _scan(String main) =>
    scanDart(fixtureProject({'lib/main.dart': main}));

void main() {
  test('an unconditional lock warns with file and line', () {
    final finding = _scan('void main() {\n$_lock}\n').single;
    expect(finding.rule.id, 'dart.orientation-lock');
    expect(finding.rule.severity, Severity.warn);
    expect(finding.file, 'lib/main.dart');
    expect(finding.line, 2);
  });

  test('files in subfolders are read', () {
    final project = fixtureProject({'lib/app/boot.dart': _lock});
    expect(scanDart(project).single.file, 'lib/app/boot.dart');
  });

  test('a lock behind a size condition is quiet', () {
    for (final condition in [
      'size.shortestSide < 600',
      'MediaQuery.of(context).size.width < 600',
      'PlatformDispatcher.instance.displays.first.size.isEmpty',
    ]) {
      expect(_scan('if ($condition) {\n$_lock}\n'), isEmpty, reason: condition);
    }
  });

  test('a condition named only in a comment or in words does not count', () {
    for (final text in [
      '// TODO: check shortestSide',
      "const title = 'This screen displays readings';",
    ]) {
      expect(_scan('$text\n$_lock'), hasLength(1), reason: text);
    }
  });

  test('a commented call is ignored', () {
    expect(_scan('// $_lock/*\n$_lock*/\n'), isEmpty);
  });

  test('a raw string ending in a backslash does not confuse comments', () {
    const source = r"""
final a = p.split(r'\'); // setPreferredOrientations(it's gone)
final b = [r'\', '/*'];
""";
    final stripped = stripComments('$source$_lock', xml: false);
    expect(stripped, isNot(contains('gone')));
    expect(_scan('$source$_lock').single.line, 3);
  });

  // spec: AR-CHK-08
  test('a project with no lib is not checked', () {
    expect(scanDart(fixtureProject({})).single.rule.id, 'dart.not-checked');
  });

  test('a file that is not text is not checked', () {
    final project = fixtureProject({'lib/main.dart': ''});
    File('${project.path}/lib/main.dart').writeAsBytesSync([0xff, 0xfe, 0xfd]);
    final finding = scanDart(project).single;
    expect(finding.rule.id, 'dart.not-checked');
    expect(finding.file, 'lib/main.dart');
  });
}
