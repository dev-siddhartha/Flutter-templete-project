import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';

/// Sends logged errors to Crashlytics in release builds. It is static so that a
/// start that fails before dependency injection is ready is reported too.
abstract final class CrashReporter {
  static Future<void>? _starting;

  /// Safe to call again: a failed attempt can be retried.
  static Future<void> start() => _starting ??= _start();

  static Future<void> _start() async {
    try {
      await Firebase.initializeApp();
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
        kReleaseMode,
      );
      if (kReleaseMode) AppLogger.reporter = _send;
    } catch (_) {
      _starting = null;
      rethrow;
    }
  }

  static void _send(LoggedError error) => unawaited(
    FirebaseCrashlytics.instance
        .recordError(
          error.type,
          error.stack,
          reason: error.operation,
          fatal: error.fatal,
        )
        .catchError((Object _) => AppLogger.warning('Error was not reported')),
  );
}
