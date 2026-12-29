import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/core/session/session_tokens.dart';

abstract interface class AuthRepository {
  FutureResult<SessionTokens> loginUser({
    required String username,
    required String password,
  });
  FutureResult<SessionTokens> refreshSession({required String refreshToken});
  FutureResult<Unit> logout({required SessionTokens tokens});
}
