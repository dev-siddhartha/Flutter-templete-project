import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_template/core/services/device_integrity/device_integrity_state.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_result.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_service.dart';
import 'package:flutter_template/core/services/device_integrity/security_event_reporter.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:injectable/injectable.dart';

/// Checks the device at launch and whenever the app returns to the foreground.
@lazySingleton
class DeviceIntegrityService with WidgetsBindingObserver {
  DeviceIntegrityService(
    this._security,
    this._state,
    this._session,
    this._reporter,
  );

  final DeviceSecurityService _security;
  final DeviceIntegrityState _state;
  final SessionStore _session;
  final SecurityEventReporter _reporter;

  @visibleForTesting
  Duration recheckInterval = const Duration(seconds: 30);

  // Two clocks: the user can change one, and the other stops while the phone sleeps.
  final Stopwatch _sinceLastCheck = Stopwatch();
  DateTime _lastCheckAt = DateTime.now();
  bool _checking = false;
  SecurityEvent? _lastReported;

  Future<DeviceSecurityResult> checkAtLaunch() async {
    final result = await _security.evaluate();
    _markChecked();
    _state.update(result);
    return result;
  }

  void _markChecked() {
    _sinceLastCheck
      ..reset()
      ..start();
    _lastCheckAt = DateTime.now();
  }

  bool get _checkedRecently {
    final wallClock = DateTime.now().difference(_lastCheckAt);
    return _sinceLastCheck.elapsed < recheckInterval &&
        !wallClock.isNegative &&
        wallClock < recheckInterval;
  }

  /// Sends the launch result once the session is known and Firebase is up.
  Future<void> reportLaunch() => _report(SecurityCheckTrigger.launch);

  void watchForeground() => WidgetsBinding.instance.addObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(recheck());
  }

  Future<void> recheck() async {
    if (_checking || _checkedRecently) return;
    _checking = true;
    try {
      final result = await _security.evaluate();
      _markChecked();
      _state.update(result);
      await _report(SecurityCheckTrigger.resume);
    } finally {
      _checking = false;
    }
  }

  Future<void> _report(SecurityCheckTrigger trigger) async {
    final result = _state.result;
    if (result == null || !(result.appCompromised || result.deviceUnsafe)) {
      _lastReported = null;
      return;
    }
    final event = SecurityEvent(
      trigger: trigger,
      outcome: result.appCompromised
          ? SecurityCheckOutcome.blockedEveryone
          : _session.isSignedIn
          ? SecurityCheckOutcome.blocked
          : SecurityCheckOutcome.warned,
      risks: [for (final risk in result.risks) risk.name]..sort(),
      failedChecks: result.failedChecks,
    );
    if (event.sameFinding(_lastReported)) return;
    _lastReported = event;
    await _reporter.report(event);
  }

  @disposeMethod
  void dispose() => WidgetsBinding.instance.removeObserver(this);
}
