import 'dart:io';

import 'finding.dart';
import 'rules.dart';
import 'source_text.dart';

const _plistPath = 'ios/Runner/Info.plist';
const _pbxprojPath = 'ios/Runner.xcodeproj/project.pbxproj';

final _sceneManifest = RegExp('<key>UIApplicationSceneManifest</key>');
final _launchScreen =
    RegExp('<key>(?:UILaunchStoryboardName|UILaunchStoryboards|'
        'UILaunchScreen|UILaunchScreens)</key>');
final _fullScreen = RegExp(
  r'<key>UIRequiresFullScreen(?:~ipad)?</key>\s*(<true\s*/>|<false\s*/>)?',
);
final _orientation = RegExp('<string>UIInterfaceOrientation'
    '(Portrait|PortraitUpsideDown|LandscapeLeft|LandscapeRight)</string>');
final _deviceFamily = RegExp(r'\bTARGETED_DEVICE_FAMILY\s*=\s*([^;\n]*);');

/// The iOS rules applied to [project]. spec: AR-CHK-05
List<Finding> scanIos(Directory project) {
  if (!Directory('${project.path}/ios').existsSync()) {
    return const [Finding(iosNotChecked, detail: 'No ios directory.')];
  }
  final findings = <Finding>[];
  final iPad = _scanDeviceFamily(project, findings);
  _scanPlist(project, findings, iPad: iPad);
  return findings;
}

/// Whether the app is built for iPad; false when that cannot be told.
bool _scanDeviceFamily(Directory project, List<Finding> findings) {
  void notChecked(String detail) =>
      findings.add(Finding(iosNotChecked, file: _pbxprojPath, detail: detail));

  final source = readOrNull('${project.path}/$_pbxprojPath');
  if (source == null) {
    notChecked('No Xcode project: device family and iPad orientations.');
    return false;
  }
  final pbxproj = stripComments(source, xml: false);
  final matches = _deviceFamily.allMatches(pbxproj).toList();
  final families = [
    for (final match in matches) match[1]!.replaceAll('"', '').trim(),
  ];
  if (families.any((f) => f.split(',').contains('2'))) return true;
  if (families.isEmpty || families.any((f) => f.contains(r'$'))) {
    notChecked('TARGETED_DEVICE_FAMILY is not readable: device family and '
        'iPad orientations.');
  } else {
    findings.add(Finding(iosIphoneOnly,
        file: _pbxprojPath, line: lineOf(pbxproj, matches.first.start)));
  }
  return false;
}

void _scanPlist(
  Directory project,
  List<Finding> findings, {
  required bool iPad,
}) {
  void add(Rule rule, {int? line, String? detail}) =>
      findings.add(Finding(rule, file: _plistPath, line: line, detail: detail));

  final source = readOrNull('${project.path}/$_plistPath');
  final plist = source == null ? '' : stripComments(source, xml: true);
  // A missing or binary file has no readable XML; neither does a broken one.
  if (!plist.contains('</plist>') || plist.contains('<!--')) {
    add(iosNotChecked, detail: 'Info.plist is missing or not an XML plist.');
    return;
  }

  if (!plist.contains(_sceneManifest)) add(iosNoSceneManifest);
  if (!plist.contains(_launchScreen)) add(iosNoLaunchScreen);

  for (final match in _fullScreen.allMatches(plist)) {
    final value = match[1];
    final line = lineOf(plist, match.start);
    if (value == null) {
      add(iosNotChecked,
          line: line, detail: 'UIRequiresFullScreen is not true or false.');
    } else if (value.startsWith('<true')) {
      add(iosRequiresFullScreen, line: line);
    }
  }

  if (!iPad) return;
  RegExpMatch? list(String suffix) => RegExp(
        '<key>UISupportedInterfaceOrientations$suffix</key>'
        r'\s*(?:<array\s*/>|<array>([\s\S]*?)</array>)',
      ).firstMatch(plist);
  final orientations = list('~ipad') ?? list('');
  if (orientations == null) {
    add(iosNotChecked, detail: 'No list of supported orientations.');
    return;
  }
  final declared = {
    for (final m in _orientation.allMatches(orientations[1] ?? '')) m[1],
  };
  if (declared.length < 4) {
    add(iosIpadOrientations,
        line: lineOf(plist, orientations.start),
        detail: '${declared.length} of 4 orientations are declared.');
  }
}
