import 'package:flutter/foundation.dart';
import 'package:flutter_template/core/constants/environment_config.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_checks.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_result.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:injectable/injectable.dart';
import 'package:jailbreak_root_detection/jailbreak_root_detection.dart';

@lazySingleton
class DeviceSecurityService {
  DeviceSecurityService(
    this._config,
    this._checks, {
    @ignoreParam TargetPlatform? platform,
    @ignoreParam this._debugBuild = kDebugMode,
    @ignoreParam this._timeout = const Duration(seconds: 10),
  }) : _platform = platform ?? defaultTargetPlatform;

  final EnvironmentConfig _config;
  final DeviceSecurityChecks _checks;
  final TargetPlatform _platform;
  final bool _debugBuild;
  final Duration _timeout;

  Future<DeviceSecurityResult> evaluate() async {
    final android = _platform == TargetPlatform.android;
    final ios = _platform == TargetPlatform.iOS;
    if (kIsWeb || (!android && !ios)) return const DeviceSecurityResult();

    final risks = <DeviceRisk>{};
    final failed = <String>[];

    // A check that throws, hangs or gives no answer never counts as clean.
    Future<void> run(String name, Future<void> Function() check) async {
      try {
        await check().timeout(_timeout);
      } catch (_) {
        failed.add(name);
        risks.add(DeviceRisk.checkFailed);
      }
    }

    Future<void> native(String method, DeviceRisk risk) =>
        run(method, () async {
          final found = await _checks.native<bool>(method);
          if (found == null) throw StateError('No answer');
          if (found) risks.add(risk);
        });

    await Future.wait([
      run('deviceIssues', () async {
        for (final issue in await _checks.deviceIssues()) {
          final risk = _riskOf(issue);
          if (risk != null) risks.add(risk);
        }
      }),
      if (android) ...[
        native('checkFridaPort', DeviceRisk.hookingTool),
        native('checkProcMaps', DeviceRisk.injectedLibrary),
        native('checkTracerPid', DeviceRisk.debugger),
        run('signature', () => _checkSignature(risks)),
      ],
      if (ios) ...[
        native('checkFridaPort', DeviceRisk.hookingTool),
        native('checkInjectedLibraries', DeviceRisk.injectedLibrary),
        run('bundleId', () => _checkBundleId(risks)),
      ],
    ]);

    failed.sort();
    final result = DeviceSecurityResult(
      // A copy: a check that timed out may still finish later.
      risks: {...risks},
      failedChecks: [...failed],
      allowed: _allowed(risks),
    );
    if (risks.isNotEmpty) {
      AppLogger.warning(
        'Device risks: ${risks.map((r) => r.name).join(', ')}; '
        'failed checks: ${failed.join(', ')}; allowed: ${result.allowed.map((r) => r.name).join(', ')}',
      );
    }
    return result;
  }

  Set<DeviceRisk> _allowed(Set<DeviceRisk> risks) {
    if (!_debugBuild) return const {};
    final emulator =
        _config.allowEmulator && risks.contains(DeviceRisk.emulator);
    return {
      if (emulator) DeviceRisk.emulator,
      // Emulators and simulators also show signs of root.
      if (emulator || _config.allowRootedDevice) DeviceRisk.rooted,
    };
  }

  Future<void> _checkSignature(Set<DeviceRisk> risks) async {
    // Debug builds are signed with each developer's own debug key.
    if (_debugBuild) return;
    final expected = _config.androidExpectedBuildSignature
        .split(',')
        .map(_normalise)
        .where((hash) => hash.isNotEmpty);
    if (expected.isEmpty) {
      risks.add(DeviceRisk.misconfigured);
      return;
    }
    final actual = await _checks.native<String>('getSignatureHash');
    if (actual == null || actual.isEmpty) {
      throw StateError('No signing certificate');
    }
    if (!expected.contains(_normalise(actual))) {
      risks.add(DeviceRisk.tamperedApp);
    }
  }

  Future<void> _checkBundleId(Set<DeviceRisk> risks) async {
    // Must come from the build: an ID read from the running app always matches.
    final expected = _config.iosExpectedBundleId;
    if (expected.isEmpty) {
      risks.add(DeviceRisk.misconfigured);
      return;
    }
    if (await _checks.isBundleTampered(expected)) {
      risks.add(DeviceRisk.tamperedApp);
    }
  }

  static String _normalise(String hash) =>
      hash.toLowerCase().replaceAll(RegExp('[: ]'), '');

  static DeviceRisk? _riskOf(JailbreakIssue issue) => switch (issue) {
    JailbreakIssue.jailbreak ||
    // On iOS this mixes injected tools, which the native checks look for, with
    // plain signs of a jailbreak such as an open SSH port.
    JailbreakIssue.reverseEngineered ||
    JailbreakIssue.cydiaFound ||
    // The plugin reports Magisk under a name its own enum doesn't have.
    JailbreakIssue.unknown => DeviceRisk.rooted,
    JailbreakIssue.fridaFound => DeviceRisk.hookingTool,
    JailbreakIssue.notRealDevice => DeviceRisk.emulator,
    JailbreakIssue.onExternalStorage => DeviceRisk.externalStorage,
    JailbreakIssue.tampered => DeviceRisk.tamperedApp,
    // Ordinary phones have these: a proxy is common on office networks, and on
    // Android "debugged" only means that USB debugging is switched on.
    JailbreakIssue.proxied ||
    JailbreakIssue.debugged ||
    JailbreakIssue.devMode => null,
  };
}
