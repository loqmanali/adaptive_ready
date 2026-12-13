import 'dart:io';

import 'finding.dart';
import 'rules.dart';
import 'source_text.dart';

final _lockCall = RegExp(r'\bsetPreferredOrientations\s*\(');

// ponytail: text heuristic per file; a condition kept in another file is a
// false warn. Use the analyzer only if that bites.
final _sizeCondition = RegExp(r'\bshortestSide\b|\bsize\.width\b|\.displays\b');

/// Orientation locks under `lib/` with no screen-size condition beside them.
/// spec: AR-CHK-06
List<Finding> scanDart(Directory project) {
  final List<String> paths;
  try {
    paths = [
      for (final entry in Directory('${project.path}/lib')
          .listSync(recursive: true, followLinks: false))
        if (entry is File && entry.path.endsWith('.dart')) entry.path,
    ]..sort();
  } on FileSystemException {
    return const [
      Finding(dartNotChecked, detail: 'No readable lib directory.'),
    ];
  }

  final findings = <Finding>[];
  for (final path in paths) {
    final file = path.substring(project.path.length + 1);
    final source = readOrNull(path);
    if (source == null) {
      findings.add(Finding(dartNotChecked,
          file: file, detail: 'The file could not be read.'));
      continue;
    }
    final code = stripComments(source, xml: false);
    if (_sizeCondition.hasMatch(code)) continue;
    for (final call in _lockCall.allMatches(code)) {
      findings.add(Finding(dartOrientationLock,
          file: file, line: lineOf(code, call.start)));
    }
  }
  return findings;
}
