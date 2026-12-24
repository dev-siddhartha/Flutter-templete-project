import 'package:flutter_template/core/session/session_refresh_handler.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:fpdart/fpdart.dart';

abstract interface class AuthSessionService implements SessionRefreshHandler {
  FutureResult<Unit> restoreSession();
  FutureResult<Unit> logout();
}
