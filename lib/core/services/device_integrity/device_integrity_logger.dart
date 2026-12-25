import 'dart:async';
import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:injectable/injectable.dart';
import 'package:jailbreak_root_detection/jailbreak_root_detection.dart';

/// Runs generic device integrity probes and records their signal names.
///
/// This service is observational. Findings and probe failures never affect
/// startup, authentication, navigation, or API access.
@lazySingleton
class DeviceIntegrityLogger with WidgetsBindingObserver {
  static const _minimumRecheckInterval = Duration(seconds: 30);

  bool _started = false;
  bool _checking = false;
  DateTime? _lastCheckAt;

  /// Starts a best-effort launch check and a throttled foreground check.
  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    unawaited(_check(trigger: 'launch'));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_check(trigger: 'resume'));
    }
  }

  Future<void> _check({required String trigger}) async {
    if (kIsWeb || (!io.Platform.isAndroid && !io.Platform.isIOS)) return;

    final now = DateTime.now();
    final lastCheckAt = _lastCheckAt;
    if (_checking ||
        (lastCheckAt != null &&
            now.difference(lastCheckAt) < _minimumRecheckInterval)) {
      return;
    }

    _checking = true;
    _lastCheckAt = now;
    try {
      final issues = await JailbreakRootDetection.instance.checkForIssues;
      final names = issues.map((issue) => issue.name).toSet().toList()..sort();

      if (names.isEmpty) {
        AppLogger.info(
          'Device integrity check completed: no reported signals ($trigger)',
        );
      } else {
        AppLogger.warning(
          'Device integrity signals detected ($trigger): ${names.join(', ')}',
        );
      }
    } catch (error) {
      // Keep logs useful without exposing plugin details or device data.
      AppLogger.error(
        'Device integrity check could not complete',
        error: error,
      );
    } finally {
      _checking = false;
    }
  }
}
