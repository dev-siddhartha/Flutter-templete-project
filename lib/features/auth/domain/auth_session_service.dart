import 'package:flutter_template/core/session/session_refresh_handler.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:fpdart/fpdart.dart';

abstract interface class AuthSessionService implements SessionRefreshHandler {
  /// Refreshes the stored session. If the server can't be reached, the app opens
  /// with it unconfirmed.
  FutureResult<Unit> restoreSession();
  FutureResult<Unit> logout();
}
