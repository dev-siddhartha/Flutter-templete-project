import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/type_defs.dart';

abstract interface class SessionRefreshHandler {
  FutureResult<Unit> refreshSession();
  Future<void> clearSession();
}
