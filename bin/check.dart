import 'dart:io';

import 'package:adaptive_ready/src/check/report.dart';
import 'package:adaptive_ready/src/check/run_check.dart';

const _usage = 'Usage: dart run adaptive_ready:check [--strict] [project dir]';

/// Exit codes: 0 clean, 1 a failing rule, 2 nothing was checked.
void main(List<String> args) {
  final strict = args.contains('--strict');
  final rest = args.where((a) => a != '--strict').toList();
  if (rest.length > 1 || rest.any((a) => a.startsWith('-'))) {
    stderr.writeln(_usage);
    exitCode = 2;
    return;
  }
  final project = Directory(rest.isEmpty ? '.' : rest.single);
  if (!isFlutterProject(project)) {
    stderr.writeln('Not a Flutter project: ${project.path}');
    exitCode = 2;
    return;
  }
  final findings = runCheck(project);
  final today = DateTime.now();
  stdout.write(formatReport(findings, today: today));
  exitCode = exitCodeFor(findings, today: today, strict: strict);
}
