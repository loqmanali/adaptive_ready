import 'dart:io';

import 'package:adaptive_ready/src/check/android_scan.dart';
import 'package:adaptive_ready/src/check/finding.dart';
import 'package:adaptive_ready/src/check/source_text.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture.dart';

const _manifestPath = 'android/app/src/main/AndroidManifest.xml';
const _gradlePath = 'android/app/build.gradle.kts';
const _allChanges = 'orientation|screenSize|smallestScreenSize|screenLayout';

String _manifest({
  String application = '',
  String activity = '',
  String? configChanges = _allChanges,
  String extra = '',
}) =>
    '''
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">
    <application android:name="\${applicationName}" $application>
        <activity
            android:name=".MainActivity"
            ${configChanges == null ? '' : 'android:configChanges="$configChanges"'}
            $activity>
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
        $extra
    </application>
</manifest>
''';

String _gradle(String targetSdk) => '''
android {
    defaultConfig {
        targetSdk = $targetSdk
    }
}
''';

Directory _project({
  String? manifest,
  String? gradle,
  Map<String, String> files = const {},
}) =>
    fixtureProject({
      _manifestPath: manifest ?? _manifest(),
      _gradlePath: gradle ?? _gradle('37'),
      ...files,
    });

List<Finding> _scan(Directory project) =>
    scanAndroid(project, environment: const {});

List<String> _ids(Directory project) =>
    [for (final f in _scan(project)) f.rule.id];

void main() {
  test('a clean project has no android findings', () {
    expect(_ids(_project()), isEmpty);
  });

  group('targetSdk', () {
    test('below 36 fails both rules, with file and line', () {
      final findings = _scan(_project(gradle: _gradle('35')));
      expect(findings.map((f) => f.rule.id),
          ['android.target-sdk-36', 'android.target-sdk-37']);
      expect(findings.first.file, _gradlePath);
      expect(findings.first.line, 3);
    });

    test('36 fails only target-sdk-37', () {
      expect(_ids(_project(gradle: _gradle('36'))), ['android.target-sdk-37']);
    });

    test('is read from a Groovy build.gradle when there is no kts', () {
      final project = fixtureProject({
        _manifestPath: _manifest(),
        'android/app/build.gradle':
            'android { defaultConfig { targetSdkVersion 36 } }\n',
      });
      expect(_ids(project), ['android.target-sdk-37']);
    });

    // spec: AR-CHK-08
    test('flutter.targetSdkVersion is resolved from the fixture SDK', () {
      const extension = 'sdk/packages/flutter_tools/gradle/src/main/kotlin/'
          'FlutterExtension.kt';
      final project = _project(
        gradle: _gradle('flutter.targetSdkVersion'),
        files: {extension: '    val targetSdkVersion: Int = 36\n'},
      );
      File('${project.path}/android/local.properties')
          .writeAsStringSync('flutter.sdk=${project.path}/sdk\n');
      expect(_ids(project), ['android.target-sdk-37']);
      File('${project.path}/android/local.properties').deleteSync();
      expect(
        scanAndroid(project,
                environment: {'FLUTTER_ROOT': '${project.path}/sdk'})
            .map((f) => f.rule.id),
        ['android.target-sdk-37'],
      );
    });

    test('an unresolvable targetSdk is not checked', () {
      for (final value in [
        'flutter.targetSdkVersion',
        'libs.versions.target.get().toInt()',
        '30 + 7',
      ]) {
        expect(_ids(_project(gradle: _gradle(value))), ['android.not-checked'],
            reason: value);
      }
      expect(_ids(_project(gradle: 'android {}\n')), ['android.not-checked']);
    });

    test('a targetSdk of lint or testOptions does not count', () {
      const gradle = '''
android {
    lint { targetSdk = 30 }
    testOptions {
        unitTests { isIncludeAndroidResources = true }
        targetSdk = 31
    }
    lintOptions { targetSdkVersion 32 }
    lint.targetSdk = 33
    testOptions.targetSdk = 34
    defaultConfig { targetSdk = 37 }
}
''';
      expect(_ids(_project(gradle: gradle)), isEmpty);
      expect(
        _ids(_project(gradle: 'android { lint { targetSdk = 37 } }\n')),
        ['android.not-checked'],
      );
    });

    test('a commented-out targetSdk is ignored', () {
      const gradle = '''
/* outer /* inner */ targetSdk = 30 */
// targetSdk = 31
val url = "https://example.com/a" ; val glob = "src/*"
android { defaultConfig { targetSdk = 37 } } /* targetSdk = 32 */
''';
      expect(_ids(_project(gradle: gradle)), isEmpty);
    });
  });

  group('manifest', () {
    test('a screenOrientation lock warns with file and line', () {
      final finding = _scan(_project(
        manifest: _manifest(activity: 'android:screenOrientation="portrait"'),
      )).single;
      expect(finding.rule.id, 'android.orientation-lock');
      expect(finding.file, _manifestPath);
      expect(finding.line, 7);
    });

    test('unrestricted orientations are quiet', () {
      for (final value in [
        'unspecified',
        'fullSensor',
        'user',
        'fullUser',
        'sensor',
        'behind',
      ]) {
        final manifest =
            _manifest(activity: 'android:screenOrientation="$value"');
        expect(_ids(_project(manifest: manifest)), isEmpty, reason: value);
      }
    });

    test('resizeableActivity false', () {
      final manifest =
          _manifest(application: 'android:resizeableActivity="false"');
      expect(_ids(_project(manifest: manifest)), ['android.not-resizeable']);
    });

    test('maxAspectRatio attribute and meta-data', () {
      for (final manifest in [
        _manifest(activity: 'android:maxAspectRatio="2.1"'),
        _manifest(
            extra: '<meta-data android:name="android.max_aspect" '
                'android:value="2.1"/>'),
      ]) {
        expect(
            _ids(_project(manifest: manifest)), ['android.max-aspect-ratio']);
      }
    });

    test('the restricted resizability opt-out', () {
      String property(String value) => _manifest(
          extra: '<property android:name="android.window.'
              'PROPERTY_COMPAT_ALLOW_RESTRICTED_RESIZABILITY" '
              'android:value="$value"/>');
      expect(_ids(_project(manifest: property('true'))),
          ['android.resizability-opt-out']);
      expect(_ids(_project(manifest: property('false'))), isEmpty);
      expect(_ids(_project(manifest: property(r'${optOut}'))),
          ['android.not-checked']);
    });

    test('missing configChanges values are named', () {
      final finding = _scan(_project(
        manifest: _manifest(configChanges: 'orientation|screenSize'),
      )).single;
      expect(finding.rule.id, 'android.config-changes');
      expect(finding.detail, 'Missing: smallestScreenSize, screenLayout');
      final absent =
          _scan(_project(manifest: _manifest(configChanges: null))).single;
      expect(absent.rule.id, 'android.config-changes');
    });

    test('configChanges is judged on the main activity only', () {
      final manifest = _manifest(
          extra: '<activity android:name=".Other" '
              'android:configChanges="orientation"/>');
      expect(_ids(_project(manifest: manifest)), isEmpty);
    });

    test('the launcher activity is the main one when none has the name', () {
      final manifest = _manifest(configChanges: 'orientation')
          .replaceFirst('.MainActivity', '.HomeActivity');
      expect(_ids(_project(manifest: manifest)), ['android.config-changes']);
    });

    test('a commented-out screenOrientation is ignored', () {
      final manifest = _manifest(
          extra: '<!--\n<activity android:name=".Old" '
              'android:screenOrientation="portrait"/>\n-->');
      expect(_ids(_project(manifest: manifest)), isEmpty);
    });

    test('tools attributes and removed elements are not settings', () {
      final manifest = _manifest(
        activity: 'tools:screenOrientation="portrait" '
            'tools:remove="android:maxAspectRatio"',
        extra: '<activity android:name="lib.Scanner" '
            'android:screenOrientation="portrait" tools:node="remove"/>',
      );
      expect(_ids(_project(manifest: manifest)), isEmpty);
    });

    // spec: AR-CHK-08
    test('a placeholder or resource value is not checked', () {
      for (final manifest in [
        _manifest(activity: r'android:screenOrientation="${orientation}"'),
        _manifest(application: 'android:resizeableActivity="@bool/resize"'),
        _manifest(configChanges: r'${changes}'),
      ]) {
        expect(_ids(_project(manifest: manifest)), ['android.not-checked']);
      }
    });

    test('a missing or broken manifest is not checked', () {
      expect(_ids(fixtureProject({_gradlePath: _gradle('37')})),
          ['android.not-checked']);
      for (final manifest in [
        '<manifest><application>',
        '${_manifest()}<!-- never closed',
        '<manifest><application/></manifest>',
      ]) {
        expect(_ids(_project(manifest: manifest)), ['android.not-checked'],
            reason: manifest);
      }
    });
  });

  test('a project with no android directory is not checked', () {
    expect(_ids(fixtureProject({})), ['android.not-checked']);
  });

  group('stripComments', () {
    test('keeps every line and offset', () {
      const text = 'a\n<!-- b\nc -->\nd';
      final stripped = stripComments(text, xml: true);
      expect(stripped, hasLength(text.length));
      expect(stripped.split('\n').map((l) => l.trim()), ['a', '', '', 'd']);
      expect(lineOf(stripped, stripped.indexOf('d')), 4);
    });

    test('leaves // and /* inside strings alone', () {
      const text = '''
a("https://x.dev/*") // gone
b('//kept') /* gone
*/ c("""
// kept
""") d("\\"//kept")''';
      final stripped = stripComments(text, xml: false);
      expect(stripped, isNot(contains('gone')));
      expect('kept'.allMatches(stripped), hasLength(3));
      expect(stripped, contains('https://x.dev/*'));
      expect(stripped.split('\n'), hasLength(text.split('\n').length));
    });
  });
}
