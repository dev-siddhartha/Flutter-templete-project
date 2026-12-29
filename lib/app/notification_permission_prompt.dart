import 'dart:async';

import 'package:flutter_template/core/services/firebase/firebase_service.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:injectable/injectable.dart';

/// Asks for notification permission after sign-in, never during startup.
@lazySingleton
class NotificationPermissionPrompt {
  NotificationPermissionPrompt(this._session, this._firebase);

  final SessionStore _session;
  final AbsFirebaseService _firebase;
  bool _asked = false;

  void start() {
    _session.addListener(_ask);
    _ask();
  }

  void _ask() {
    if (_asked || !_session.isSignedIn) return;
    _asked = true;
    unawaited(_request());
  }

  Future<void> _request() async {
    try {
      await _firebase.requestNotificationPermission();
    } catch (error, stack) {
      AppLogger.error(
        'Notification permission request failed',
        error: error,
        stack: stack,
      );
    }
  }

  @disposeMethod
  void dispose() => _session.removeListener(_ask);
}
