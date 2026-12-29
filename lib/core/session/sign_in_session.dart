import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/type_defs.dart';

abstract interface class SignInSession {
  FutureResult<int> beginSignIn();
  FutureResult<Unit> establish(SessionTokens tokens, int generation);
}
