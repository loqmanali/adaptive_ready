import 'finding.dart';

/// What no file can prove. spec: AR-CHK-07
const manualChecklist = '''
Check by hand (files cannot prove these):
  [ ] The camera preview keeps its shape when the window is resized, turned or folded.
  [ ] The app resumes correctly in multi-window and split screen.
  [ ] Every screen works with a keyboard.
  [ ] Lists and buttons work with a mouse or trackpad.
  [ ] Input fields work with a stylus.
  [ ] The App Store build is made with the 27 SDK or later.
  [ ] The store listings have large-screen screenshots (Play: 3 foldable and 2 phone).
''';

/// 1 when a fail is in force on [today], or for any fail under [strict].
/// A fail without a date is always in force. spec: AR-CHK-03
int exitCodeFor(
  List<Finding> findings, {
  required DateTime today,
  bool strict = false,
}) =>
    findings.any((f) =>
            f.rule.severity == Severity.fail &&
            (strict || _inForce(f.rule, today)))
        ? 1
        : 0;

/// The findings followed by [manualChecklist]. spec: AR-CHK-02, AR-CHK-07
String formatReport(List<Finding> findings, {required DateTime today}) {
  final out = StringBuffer();
  if (findings.isEmpty) out.writeln('No findings from the file checks.\n');
  for (final Finding(:rule, :file, :line, :detail) in findings) {
    final effective = rule.effective;
    final date = effective == null
        ? ''
        : ' (${_inForce(rule, today) ? 'in force since' : 'from'} '
            '${effective.toIso8601String().substring(0, 10)})';
    out.writeln('${_label(rule.severity)}  ${rule.id}$date');
    if (file != null) out.writeln('  $file${line == null ? '' : ':$line'}');
    out.writeln('  ${rule.message}');
    if (detail != null) out.writeln('  $detail');
    out.writeln('  ${rule.source}\n');
  }
  out.write(manualChecklist);
  return out.toString();
}

bool _inForce(Rule rule, DateTime today) =>
    !(rule.effective?.isAfter(today) ?? false);

String _label(Severity severity) => switch (severity) {
      Severity.fail => 'FAIL',
      Severity.warn => 'WARN',
      Severity.info => 'INFO',
      Severity.notChecked => 'NOT CHECKED',
    };
