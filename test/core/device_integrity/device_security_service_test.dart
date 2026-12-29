import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_template/core/constants/environment_config.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_checks.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_result.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jailbreak_root_detection/jailbreak_root_detection.dart';

const _signature = 'AB:CD:EF:01';
const _bundleId = 'com.example.app';

/// Every check answers clean unless a test says otherwise.
class _Checks implements DeviceSecurityChecks {
  List<JailbreakIssue> issues = [];
  bool bundleTampered = false;
  final Map<String, Object?> answers = {'getSignatureHash': 'abcdef01'};
  final Set<String> broken = {};
  final List<String> asked = [];
  Completer<List<JailbreakIssue>>? pending;

  @override
  Future<List<JailbreakIssue>> deviceIssues() async {
    if (broken.contains('deviceIssues')) throw StateError('broken');
    return pending?.future ?? issues;
  }

  @override
  Future<bool> isBundleTampered(String expectedBundleId) async {
    asked.add('bundle:$expectedBundleId');
    if (broken.contains('bundleId')) throw StateError('broken');
    return bundleTampered;
  }

  @override
  Future<T?> native<T>(String method) async {
    asked.add(method);
    if (broken.contains(method)) throw StateError('broken');
    return (answers.containsKey(method) ? answers[method] : false) as T?;
  }
}

void main() {
  late _Checks checks;
  setUp(() => checks = _Checks());

  Future<DeviceSecurityResult> evaluate(
    TargetPlatform platform, {
    String environment = 'prod',
    String signature = _signature,
    String bundleId = _bundleId,
    bool debugBuild = false,
    bool allowEmulator = false,
    bool allowRootedDevice = false,
  }) => DeviceSecurityService(
    EnvironmentConfig.forTesting(
      appEnvironment: environment,
      baseUrl: 'https://example.com',
      androidExpectedBuildSignature: signature,
      iosExpectedBundleId: bundleId,
      allowEmulator: allowEmulator,
      allowRootedDevice: allowRootedDevice,
    ),
    checks,
    platform: platform,
    debugBuild: debugBuild,
    timeout: const Duration(milliseconds: 50),
  ).evaluate();

  const android = TargetPlatform.android;
  const ios = TargetPlatform.iOS;

  test('a clean phone passes on both platforms', () async {
    for (final platform in [android, ios]) {
      final result = await evaluate(platform);
      expect(result.risks, isEmpty, reason: platform.name);
      expect(result.appCompromised || result.deviceUnsafe, isFalse);
    }
    expect(checks.asked, contains('bundle:$_bundleId'));
  });

  test('each plugin signal has the agreed effect', () async {
    for (final (issue, risk) in [
      (JailbreakIssue.jailbreak, DeviceRisk.rooted),
      (JailbreakIssue.reverseEngineered, DeviceRisk.rooted),
      (JailbreakIssue.cydiaFound, DeviceRisk.rooted),
      (JailbreakIssue.unknown, DeviceRisk.rooted),
      (JailbreakIssue.notRealDevice, DeviceRisk.emulator),
      (JailbreakIssue.onExternalStorage, DeviceRisk.externalStorage),
    ]) {
      checks.issues = [issue];
      final result = await evaluate(android);
      expect(result.risks, {risk}, reason: issue.name);
      expect(result.deviceUnsafe, isTrue, reason: issue.name);
      expect(result.appCompromised, isFalse, reason: issue.name);
    }
  });

  test('a proxy, USB debugging and developer mode are not risks', () async {
    checks.issues = [
      JailbreakIssue.proxied,
      JailbreakIssue.debugged,
      JailbreakIssue.devMode,
    ];
    expect((await evaluate(android)).risks, isEmpty);
    expect((await evaluate(ios)).risks, isEmpty);
  });

  test('Frida and injected libraries compromise the app on iOS', () async {
    checks.issues = [JailbreakIssue.fridaFound];
    expect((await evaluate(ios)).appCompromised, isTrue);
    for (final (method, risk) in [
      ('checkFridaPort', DeviceRisk.hookingTool),
      ('checkInjectedLibraries', DeviceRisk.injectedLibrary),
    ]) {
      checks = _Checks()..answers[method] = true;
      final result = await evaluate(ios);
      expect(result.risks, {risk});
      expect(result.appCompromised, isTrue);
      checks = _Checks()..broken.add(method);
      expect((await evaluate(ios)).failedChecks, [method]);
    }
  });

  test('a tool that changes the running app compromises it', () async {
    for (final (method, risk) in [
      ('checkFridaPort', DeviceRisk.hookingTool),
      ('checkProcMaps', DeviceRisk.injectedLibrary),
      ('checkTracerPid', DeviceRisk.debugger),
    ]) {
      checks = _Checks()..answers[method] = true;
      final result = await evaluate(android);
      expect(result.risks, {risk});
      expect(result.appCompromised, isTrue);
    }
  });

  test('another signing key or bundle ID compromises the app', () async {
    checks.answers['getSignatureHash'] = 'ffff';
    checks.bundleTampered = true;
    for (final platform in [android, ios]) {
      final result = await evaluate(platform);
      expect(result.risks, {DeviceRisk.tamperedApp});
      expect(result.appCompromised, isTrue);
    }
  });

  test('any listed signing key is accepted, written in any way', () async {
    expect(
      (await evaluate(android, signature: '11:22, abCDef01')).risks,
      isEmpty,
    );
  });

  test('a debug build skips only the signing key', () async {
    checks.answers['getSignatureHash'] = 'ffff';
    checks.answers['checkFridaPort'] = true;
    expect((await evaluate(android, signature: '', debugBuild: true)).risks, {
      DeviceRisk.hookingTool,
    });
  });

  test('missing settings block instead of switching the check off', () async {
    for (final result in [
      await evaluate(android, signature: ' , '),
      await evaluate(ios, bundleId: ''),
    ]) {
      expect(result.risks, {DeviceRisk.misconfigured});
      expect(result.appCompromised, isTrue);
    }
  });

  test('a check that breaks or gives no answer counts as failed', () async {
    for (final name in [
      'deviceIssues',
      'checkFridaPort',
      'checkProcMaps',
      'checkTracerPid',
    ]) {
      checks = _Checks()..broken.add(name);
      final result = await evaluate(android);
      expect(result.failedChecks, [name]);
      expect(result.deviceUnsafe, isTrue);
      expect(result.appCompromised, isFalse);
    }
    checks = _Checks()
      ..answers['checkProcMaps'] = null
      ..answers['getSignatureHash'] = '';
    expect((await evaluate(android)).failedChecks, [
      'checkProcMaps',
      'signature',
    ]);
    checks = _Checks()..broken.add('bundleId');
    expect((await evaluate(ios)).failedChecks, ['bundleId']);
  });

  test('a check that hangs fails and cannot change the result later', () async {
    checks.pending = Completer();
    final result = await evaluate(android);
    expect(result.failedChecks, ['deviceIssues']);
    checks.pending!.complete([JailbreakIssue.jailbreak]);
    await Future<void>.delayed(Duration.zero);
    expect(result.risks, {DeviceRisk.checkFailed});
  });

  test('every environment enforces the policy, in debug and release', () async {
    checks.issues = [JailbreakIssue.jailbreak];
    for (final environment in ['dev', 'uat', 'prod']) {
      for (final debugBuild in [true, false]) {
        final result = await evaluate(
          android,
          environment: environment,
          debugBuild: debugBuild,
        );
        expect(result.deviceUnsafe, isTrue, reason: '$environment $debugBuild');
      }
    }
  });

  test('a debug build accepts only what its settings allow', () async {
    Future<bool> unsafe(
      List<JailbreakIssue> issues, {
      bool emulator = false,
      bool rooted = false,
    }) async {
      checks.issues = issues;
      final result = await evaluate(
        android,
        debugBuild: true,
        allowEmulator: emulator,
        allowRootedDevice: rooted,
      );
      return result.deviceUnsafe;
    }

    const emulator = JailbreakIssue.notRealDevice;
    const rooted = JailbreakIssue.jailbreak;
    expect(await unsafe([emulator]), isTrue);
    expect(await unsafe([emulator], emulator: true), isFalse);
    expect(await unsafe([emulator, rooted], emulator: true), isFalse);
    expect(await unsafe([rooted], emulator: true), isTrue);
    expect(await unsafe([rooted], rooted: true), isFalse);
    expect(await unsafe([emulator], rooted: true), isTrue);
    checks.broken.add('checkProcMaps');
    expect(await unsafe([], emulator: true, rooted: true), isTrue);
  });

  test('a release build ignores the settings', () async {
    checks.issues = [JailbreakIssue.notRealDevice, JailbreakIssue.jailbreak];
    for (final environment in ['dev', 'uat', 'prod']) {
      final result = await evaluate(
        android,
        environment: environment,
        allowEmulator: true,
        allowRootedDevice: true,
      );
      expect(result.allowed, isEmpty);
      expect(result.deviceUnsafe, isTrue);
    }
  });

  test('no setting allows a changed app', () async {
    checks.bundleTampered = true;
    final result = await evaluate(
      ios,
      debugBuild: true,
      allowEmulator: true,
      allowRootedDevice: true,
    );
    expect(result.appCompromised, isTrue);
  });

  test('other platforms run no check', () async {
    expect((await evaluate(TargetPlatform.macOS)).risks, isEmpty);
    expect(checks.asked, isEmpty);
  });
}
