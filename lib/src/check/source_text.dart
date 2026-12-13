/// Text helpers shared by the scanners.
library;

import 'dart:io';

final _xmlComment = RegExp(r'<!--[\s\S]*?-->');

/// Kotlin, Gradle and Dart: a string (matched first, so `//` inside it stays)
/// or the start of a comment.
final _code = RegExp(
  // Dart raw strings, where a backslash escapes nothing.
  r'(?<![\w$])r"[^"\n]*"|'
  r"(?<![\w$])r'[^'\n]*'|"
  r'"""[\s\S]*?"""|'
  r"'''[\s\S]*?'''|"
  r'"(?:\\.|[^"\\\n])*"|'
  r"'(?:\\.|[^'\\\n])*'|"
  r'//[^\n]*|/\*',
);

/// Kotlin and Dart block comments nest.
final _inComment = RegExp(r'/\*|\*/');

String _blank(String text) => text.replaceAll(RegExp(r'[^\n]'), ' ');

/// [text] with its comments turned into spaces, so offsets and line numbers
/// stay as they were.
String stripComments(String text, {required bool xml}) {
  if (xml) return text.replaceAllMapped(_xmlComment, (m) => _blank(m[0]!));
  final out = StringBuffer();
  var depth = 0;
  for (var i = 0; i < text.length;) {
    final token = (depth == 0 ? _code : _inComment).matchAsPrefix(text, i)?[0];
    final piece = token ?? text[i];
    if (token == '/*') depth++;
    out.write(depth > 0 || piece.startsWith('//') ? _blank(piece) : piece);
    if (token == '*/') depth--;
    i += piece.length;
  }
  return out.toString();
}

/// The 1-based line holding [offset].
int lineOf(String text, int offset) =>
    '\n'.allMatches(text.substring(0, offset)).length + 1;

/// Null when the file is missing or cannot be read as text. spec: AR-CHK-08
String? readOrNull(String path) {
  try {
    return File(path).readAsStringSync();
  } on FileSystemException {
    return null;
  }
}
