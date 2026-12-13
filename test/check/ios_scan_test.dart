import 'dart:io';

import 'package:adaptive_ready/src/check/finding.dart';
import 'package:adaptive_ready/src/check/ios_scan.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture.dart';

const _plistPath = 'ios/Runner/Info.plist';
const _pbxprojPath = 'ios/Runner.xcodeproj/project.pbxproj';

const _scene = '<key>UIApplicationSceneManifest</key><dict/>';
const _launch = '<key>UILaunchStoryboardName</key><string>Launch</string>';
const _four = [
  'Portrait',
  'PortraitUpsideDown',
  'LandscapeLeft',
  'LandscapeRight',
];

String _orientations(List<String> names, {String suffix = ''}) =>
    '<key>UISupportedInterfaceOrientations$suffix</key>\n<array>\n'
    '${names.map((n) => '<string>UIInterfaceOrientation$n</string>\n').join()}'
    '</array>';

String _plist(List<String> entries) => '''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
${entries.join('\n')}
</dict>
</plist>
''';

final _clean = [_scene, _launch, _orientations(_four)];

String _pbxproj(String family) => '''
// !\$*UTF8*\$!
{
  buildSettings = {
    TARGETED_DEVICE_FAMILY = $family;
  };
}
''';

Directory _project({List<String>? entries, String? pbxproj}) => fixtureProject({
      _plistPath: _plist(entries ?? _clean),
      _pbxprojPath: pbxproj ?? _pbxproj('"1,2"'),
    });

List<String> _ids(Directory project) =>
    [for (final f in scanIos(project)) f.rule.id];

void main() {
  test('a clean project has no ios findings', () {
    expect(_ids(_project()), isEmpty);
  });

  test('no scene manifest', () {
    final finding =
        scanIos(_project(entries: [_launch, _orientations(_four)])).single;
    expect(finding.rule.id, 'ios.no-scene-manifest');
    expect(finding.rule.severity, Severity.fail);
    expect(finding.file, _plistPath);
  });

  test('no launch screen, and each of the four keys is one', () {
    expect(_ids(_project(entries: [_scene, _orientations(_four)])),
        ['ios.no-launch-screen']);
    expect(
      scanIos(_project(entries: [_scene, _orientations(_four)]))
          .single
          .rule
          .message,
      contains('already rejected'),
    );
    for (final key in [
      'UILaunchStoryboardName',
      'UILaunchStoryboards',
      'UILaunchScreen',
      'UILaunchScreens',
    ]) {
      final entries = [_scene, '<key>$key</key><dict/>', _orientations(_four)];
      expect(_ids(_project(entries: entries)), isEmpty, reason: key);
    }
  });

  test('requires full screen, with file and line', () {
    final finding = scanIos(_project(
      entries: ['<key>UIRequiresFullScreen</key>\n<true/>', ..._clean],
    )).single;
    expect(finding.rule.id, 'ios.requires-full-screen');
    expect(finding.line, 4);
  });

  test('UIRequiresFullScreen false is not reported', () {
    final entries = ['<key>UIRequiresFullScreen</key>\n<false/>', ..._clean];
    expect(_ids(_project(entries: entries)), isEmpty);
  });

  test('fewer than four iPad orientations', () {
    final three =
        _orientations(['Portrait', 'LandscapeLeft', 'LandscapeRight']);
    expect(_ids(_project(entries: [_scene, _launch, three])),
        ['ios.ipad-orientations']);
    // The ~ipad list wins over the base one, both ways.
    expect(
      _ids(_project(entries: [
        _scene,
        _launch,
        three,
        _orientations(_four, suffix: '~ipad'),
      ])),
      isEmpty,
    );
    expect(
      _ids(_project(entries: [
        ..._clean,
        _orientations(['Portrait'], suffix: '~ipad'),
      ])),
      ['ios.ipad-orientations'],
    );
  });

  test('iPhone only is info, and iPad orientations do not apply', () {
    final finding = scanIos(_project(
      entries: [
        _scene,
        _launch,
        _orientations(['Portrait'])
      ],
      pbxproj: _pbxproj('1'),
    )).single;
    expect(finding.rule.id, 'ios.iphone-only');
    expect(finding.rule.severity, Severity.info);
    expect(finding.file, _pbxprojPath);
    expect(finding.line, 4);
  });

  test('a commented key is ignored', () {
    final entries = ['<!-- <key>UIRequiresFullScreen</key><true/> -->'];
    expect(_ids(_project(entries: [...entries, ..._clean])), isEmpty);
    expect(
      _ids(_project(entries: ['<!-- $_scene -->', _launch, _clean.last])),
      ['ios.no-scene-manifest'],
    );
    expect(
      _ids(_project(
          pbxproj: '/* TARGETED_DEVICE_FAMILY = "1,2"; */\n${_pbxproj('1')}')),
      ['ios.iphone-only'],
    );
  });

  // spec: AR-CHK-08
  test('a binary plist is not checked', () {
    final project = _project();
    File('${project.path}/$_plistPath')
        .writeAsBytesSync([...'bplist00'.codeUnits, 0xd1, 0x01, 0xff, 0x00]);
    expect(_ids(project), ['ios.not-checked']);
  });

  test('what cannot be read is not checked', () {
    expect(_ids(fixtureProject({})), ['ios.not-checked']);
    expect(_ids(fixtureProject({_pbxprojPath: _pbxproj('"1,2"')})),
        ['ios.not-checked']);
    expect(_ids(fixtureProject({_plistPath: _plist(_clean)})),
        ['ios.not-checked']);
    for (final pbxproj in ['{}', _pbxproj(r'"$(FAMILY)"')]) {
      expect(_ids(_project(pbxproj: pbxproj)), ['ios.not-checked']);
    }
    expect(_ids(_project(entries: [_scene, _launch])), ['ios.not-checked']);
    expect(
      _ids(_project(entries: [
        r'<key>UIRequiresFullScreen</key><string>$(FULL)</string>',
        ..._clean,
      ])),
      ['ios.not-checked'],
    );
  });
}
