// spec: AR-CHK-02
enum Severity { fail, warn, info, notChecked }

/// One thing the checker looks for, with where the requirement comes from.
final class Rule {
  const Rule({
    required this.id,
    required this.severity,
    required this.message,
    required this.source,
    this.effective,
  });

  final String id;
  final Severity severity;
  final String message;
  final String source;

  /// The day the requirement applies from; null when it has no date.
  final DateTime? effective;
}

/// A [rule] that applies to the checked project.
final class Finding {
  const Finding(this.rule, {this.file, this.line, this.detail});

  final Rule rule;
  final String? file;
  final int? line;
  final String? detail;
}
