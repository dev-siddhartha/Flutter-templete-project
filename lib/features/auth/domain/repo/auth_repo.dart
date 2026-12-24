import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/core/session/session_tokens.dart';

abstract interface class AuthRepo {
  FutureResult<JsonMap> loginUser({
    required String username,
    required String password,
  });
  FutureResult<JsonMap> refreshSession({required String refreshToken});
  FutureResult<JsonMap> logout({required SessionTokens tokens});
}
