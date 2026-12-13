import 'dart:io';

import 'finding.dart';
import 'rules.dart';
import 'source_text.dart';

const _manifestPath = 'android/app/src/main/AndroidManifest.xml';
const _requiredChanges = [
  'orientation',
  'screenSize',
  'smallestScreenSize',
  'screenLayout',
];
const _unrestricted = [
  'unspecified',
  'fullSensor',
  'user',
  'fullUser',
  'sensor',
  'behind',
];
const _optOut = 'android.window.PROPERTY_COMPAT_ALLOW_RESTRICTED_RESIZABILITY';

// Not `flutter.targetSdkVersion`, which is a value rather than a setting.
final _targetSdk = RegExp(
  r'(?<!\w|flutter\.|lint\.|testOptions\.)targetSdk(?:Version)?(?:[ \t]*[=(]|[ \t]+)[ \t]*([^\n]*)',
);

/// Blocks whose `targetSdk` is not the app's.
final _otherBlock = RegExp(r'\b(?:lint|lintOptions|testOptions)\s*\{');

/// [gradle] with those blocks blanked, line numbers kept.
// ponytail: counts braces without reading strings; an unbalanced brace in a
// string there skews the block.
String _withoutOtherBlocks(String gradle) {
  var text = gradle;
  for (final match in _otherBlock.allMatches(gradle)) {
    var end = match.end;
    for (var depth = 1; end < text.length && depth > 0; end++) {
      if (text[end] == '{') depth++;
      if (text[end] == '}') depth--;
    }
    text = text.replaceRange(match.start, end,
        text.substring(match.start, end).replaceAll(RegExp(r'[^\n]'), ' '));
  }
  return text;
}

const _tags = r'<(activity|activity-alias|application|meta-data|property)'
    r'(?![\w.-])';
final _tagStart = RegExp(_tags);
final _element = RegExp(
  '$_tags'
  r'''((?:\s+[\w:.-]+\s*=\s*(?:"[^"]*"|'[^']*'))*)\s*/?>''',
);
final _attribute = RegExp(r'''([\w:.-]+)\s*=\s*(?:"([^"]*)"|'([^']*)')''');

typedef _Element = ({
  String tag,
  Map<String, String> attributes,
  Map<String, int> offsets,
  int start,
  int end,
});

/// The Android rules applied to [project]. [environment] stands in for the
/// process environment, where `FLUTTER_ROOT` is read. spec: AR-CHK-04
List<Finding> scanAndroid(
  Directory project, {
  Map<String, String>? environment,
}) {
  if (!Directory('${project.path}/android').existsSync()) {
    return const [
      Finding(androidNotChecked, detail: 'No android directory.'),
    ];
  }
  return [
    ..._scanGradle(project, environment ?? Platform.environment),
    ..._scanManifest(project),
  ];
}

/// Null when the file is missing or cannot be read. spec: AR-CHK-08
String? _read(String path) {
  try {
    return File(path).readAsStringSync();
  } on FileSystemException {
    return null;
  }
}

List<Finding> _scanGradle(Directory project, Map<String, String> environment) {
  var path = 'android/app/build.gradle.kts';
  if (!File('${project.path}/$path').existsSync()) {
    path = 'android/app/build.gradle';
  }
  final source = _read('${project.path}/$path');
  if (source == null) {
    return [Finding(androidNotChecked, file: path, detail: 'No build file.')];
  }
  final gradle = _withoutOtherBlocks(stripComments(source, xml: false));
  final findings = <Finding>[];
  // With several declarations (flavors), the lowest one decides.
  ({int level, int line})? lowest;
  var declared = false;
  for (final match in _targetSdk.allMatches(gradle)) {
    declared = true;
    final value = match[1]!.replaceFirst(RegExp(r'[\s)};]+$'), '');
    final line = lineOf(gradle, match.start);
    final level = value == 'flutter.targetSdkVersion'
        ? _flutterTargetSdk(project, environment)
        : int.tryParse(value);
    if (level == null) {
      findings.add(Finding(androidNotChecked,
          file: path, line: line, detail: 'Unresolved targetSdk: $value'));
    } else if (lowest == null || level < lowest.level) {
      lowest = (level: level, line: line);
    }
  }
  if (!declared) {
    findings.add(
        Finding(androidNotChecked, file: path, detail: 'No targetSdk found.'));
  }
  if (lowest != null) {
    for (final (minimum, rule) in [
      (36, androidTargetSdk36),
      (37, androidTargetSdk37),
    ]) {
      if (lowest.level < minimum) {
        findings.add(Finding(rule,
            file: path,
            line: lowest.line,
            detail: 'targetSdk is ${lowest.level}.'));
      }
    }
  }
  return findings;
}

int? _flutterTargetSdk(Directory project, Map<String, String> environment) {
  final properties = _read('${project.path}/android/local.properties') ?? '';
  final sdk = RegExp(r'^[ \t]*flutter\.sdk[ \t]*=(.*)$', multiLine: true)
          .firstMatch(properties)?[1]
          ?.trim()
          .replaceAllMapped(RegExp(r'\\(.)'), (m) => m[1]!) ??
      environment['FLUTTER_ROOT'];
  if (sdk == null) return null;
  final extension = _read('$sdk/packages/flutter_tools/gradle/src/main/kotlin/'
      'FlutterExtension.kt');
  if (extension == null) return null;
  final match = RegExp(r'\bval targetSdkVersion(?:\s*:\s*Int)?\s*=\s*(\d+)')
      .firstMatch(extension);
  return match == null ? null : int.parse(match[1]!);
}

_Element _parse(Match match) {
  final attributes = <String, String>{};
  final offsets = <String, int>{};
  final attributesStart = match.start + 1 + match[1]!.length;
  for (final a in _attribute.allMatches(match[2]!)) {
    attributes[a[1]!] = a[2] ?? a[3]!;
    offsets[a[1]!] = attributesStart + a.start;
  }
  return (
    tag: match[1]!,
    attributes: attributes,
    offsets: offsets,
    start: match.start,
    end: match.end,
  );
}

List<Finding> _scanManifest(Directory project) {
  Finding notChecked(String detail) =>
      Finding(androidNotChecked, file: _manifestPath, detail: detail);

  final source = _read('${project.path}/$_manifestPath');
  if (source == null) return [notChecked('No manifest.')];
  final xml = stripComments(source, xml: true);
  final matches = _element.allMatches(xml).toList();
  if (!xml.contains('<manifest') ||
      !xml.contains('</manifest>') ||
      xml.contains('<!--') ||
      matches.length != _tagStart.allMatches(xml).length) {
    return [notChecked('The manifest is not well-formed.')];
  }
  final elements = [
    for (final element in matches.map(_parse))
      // A removal marker is not a setting.
      if (!(element.attributes['tools:node']?.startsWith('remove') ?? false))
        element,
  ];

  final findings = <Finding>[];
  // A placeholder or resource reference proves nothing either way.
  bool unreadable(String value) =>
      value.contains(r'${') || value.startsWith('@');

  void judge(
    _Element element,
    String name,
    Rule rule,
    bool Function(String value) offends,
  ) {
    final value = element.attributes[name];
    if (value == null || !(unreadable(value) || offends(value))) return;
    findings.add(Finding(unreadable(value) ? androidNotChecked : rule,
        file: _manifestPath,
        line: lineOf(xml, element.offsets[name]!),
        detail: '$name="$value"'));
  }

  for (final element in elements) {
    final name = element.attributes['android:name'];
    switch (element.tag) {
      case 'meta-data' when name == 'android.max_aspect':
        judge(
          element,
          element.attributes.containsKey('android:value')
              ? 'android:value'
              : 'android:resource',
          androidMaxAspectRatio,
          (_) => true,
        );
      case 'property' when name == _optOut:
        judge(element, 'android:value', androidResizabilityOptOut,
            (v) => v == 'true');
      case 'application' || 'activity' || 'activity-alias':
        judge(element, 'android:screenOrientation', androidOrientationLock,
            (v) => !_unrestricted.contains(v));
        judge(element, 'android:resizeableActivity', androidNotResizeable,
            (v) => v == 'false');
        judge(element, 'android:maxAspectRatio', androidMaxAspectRatio,
            (_) => true);
    }
  }

  final main = _mainActivity(xml, elements);
  if (main == null) return [...findings, notChecked('No main activity found.')];
  final changes = main.attributes['android:configChanges'];
  if (changes != null && unreadable(changes)) {
    judge(main, 'android:configChanges', androidConfigChanges, (_) => true);
    return findings;
  }
  final handled = {...?changes?.split('|').map((c) => c.trim())};
  final missing = _requiredChanges.where((c) => !handled.contains(c)).toList();
  if (missing.isNotEmpty) {
    findings.add(Finding(androidConfigChanges,
        file: _manifestPath,
        line: lineOf(xml, main.offsets['android:configChanges'] ?? main.start),
        detail: 'Missing: ${missing.join(', ')}'));
  }
  return findings;
}

/// `.MainActivity`, else the activity with the launcher intent filter.
_Element? _mainActivity(String xml, List<_Element> elements) {
  final activities = elements.where((e) => e.tag == 'activity').toList();
  for (final activity in activities) {
    final name = activity.attributes['android:name'];
    if (name == 'MainActivity' || (name?.endsWith('.MainActivity') ?? false)) {
      return activity;
    }
  }
  for (final activity in activities) {
    if (xml.substring(activity.start, activity.end).endsWith('/>')) continue;
    final close = xml.indexOf('</activity>', activity.end);
    if (close < 0) continue;
    final body = xml.substring(activity.end, close);
    if (body.contains('android.intent.action.MAIN') &&
        body.contains('android.intent.category.LAUNCHER')) {
      return activity;
    }
  }
  return null;
}
