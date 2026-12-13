import 'package:adaptive_ready/src/check/finding.dart';
import 'package:adaptive_ready/src/check/report.dart';
import 'package:adaptive_ready/src/check/run_check.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture.dart';

final _today = DateTime(2026, 12, 13);

Finding _finding(Severity severity, [DateTime? effective]) => Finding(
      Rule(
        id: 'test.rule',
        severity: severity,
        message: 'A message.',
        source: 'https://example.com/rule',
        effective: effective,
      ),
      file: 'android/app/build.gradle.kts',
      line: 42,
      detail: 'A detail.',
    );

void main() {
  // spec: AR-CHK-03
  test('a fail whose date has passed exits 1', () {
    final findings = [_finding(Severity.fail, DateTime(2026, 8, 31))];
    expect(exitCodeFor(findings, today: _today), 1);
  });

  test('a fail is in force on its own date', () {
    final findings = [_finding(Severity.fail, DateTime(2026, 12, 13))];
    expect(exitCodeFor(findings, today: DateTime(2026, 12, 13, 9)), 1);
  });

  test('a future fail exits 0 and 1 under strict', () {
    final findings = [_finding(Severity.fail, DateTime(2027, 4, 1))];
    expect(exitCodeFor(findings, today: _today), 0);
    expect(exitCodeFor(findings, today: _today, strict: true), 1);
  });

  test('warn, info and notChecked never fail', () {
    final findings = [
      _finding(Severity.warn, DateTime(2026, 8, 31)),
      _finding(Severity.info),
      _finding(Severity.notChecked),
    ];
    expect(exitCodeFor(findings, today: _today), 0);
    expect(exitCodeFor(findings, today: _today, strict: true), 0);
  });

  // spec: AR-CHK-02
  test('the report shows id, date, source, file and line', () {
    final report = formatReport(
      [_finding(Severity.fail, DateTime(2026, 8, 31))],
      today: _today,
    );
    for (final value in [
      'test.rule',
      '2026-08-31',
      'https://example.com/rule',
      'android/app/build.gradle.kts:42',
      'A message.',
      'A detail.',
    ]) {
      expect(report, contains(value));
    }
  });

  // spec: AR-CHK-07
  test('the report always ends with the manual checklist', () {
    for (final findings in [
      <Finding>[],
      [_finding(Severity.warn)],
    ]) {
      final report = formatReport(findings, today: _today);
      for (final item in [
        'camera preview',
        'multi-window',
        'keyboard',
        'mouse',
        'stylus',
        '27 SDK',
        'screenshots',
      ]) {
        expect(report, contains(item));
      }
      expect(report, endsWith(manualChecklist));
    }
  });

  test('only a pubspec that uses Flutter is a Flutter project', () {
    expect(isFlutterProject(fixtureProject({})), isTrue);
    final dartOnly = fixtureProject({
      'pubspec.yaml': 'name: cli\n# flutter:\n#     sdk: flutter\n',
    });
    expect(isFlutterProject(dartOnly), isFalse);
    dartOnly.listSync().single.deleteSync();
    expect(isFlutterProject(dartOnly), isFalse);
  });
}
