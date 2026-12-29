import 'package:collection/collection.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_template/core/services/firebase/crash_reporter.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:injectable/injectable.dart';

enum SecurityCheckTrigger { launch, resume }

enum SecurityCheckOutcome { warned, blocked, blockedEveryone }

/// Also sent before sign-in, so it carries no user, device ID or token.
@immutable
class SecurityEvent {
  const SecurityEvent({
    required this.trigger,
    required this.outcome,
    required this.risks,
    required this.failedChecks,
  });

  final SecurityCheckTrigger trigger;
  final SecurityCheckOutcome outcome;
  final List<String> risks;
  final List<String> failedChecks;

  bool sameFinding(SecurityEvent? other) =>
      other != null &&
      outcome == other.outcome &&
      const ListEquality<String>().equals(risks, other.risks) &&
      const ListEquality<String>().equals(failedChecks, other.failedChecks);

  @override
  String toString() =>
      'device_integrity_failed trigger=${trigger.name} '
      'outcome=${outcome.name} risks=${risks.join(',')} '
      'failedChecks=${failedChecks.join(',')}';
}

abstract interface class SecurityEventReporter {
  Future<void> report(SecurityEvent event);
}

@LazySingleton(as: SecurityEventReporter)
class CrashlyticsSecurityEventReporter implements SecurityEventReporter {
  const CrashlyticsSecurityEventReporter();

  @override
  Future<void> report(SecurityEvent event) async {
    AppLogger.warning('$event');
    if (!kReleaseMode) return;
    try {
      // A start blocked at launch reports before the app sets Firebase up.
      await CrashReporter.start();
      await FirebaseCrashlytics.instance.recordError(
        'Device integrity check failed',
        null,
        reason: 'device integrity',
        information: [event.toString()],
      );
    } catch (error) {
      AppLogger.error('Security event was not sent', error: error);
    }
  }
}
