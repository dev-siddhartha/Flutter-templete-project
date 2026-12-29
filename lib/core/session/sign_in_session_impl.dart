import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/device_integrity/device_integrity_state.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/session/sign_in_session.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: SignInSession)
class SignInSessionImpl implements SignInSession {
  SignInSessionImpl(this._session, this._device);
  final SessionStore _session;
  final DeviceIntegrityState _device;

  @override
  FutureResult<int> beginSignIn() async {
    // Refused here, before any credentials are sent.
    if (!_device.signInAllowed) {
      return const Left(Failure(FailureCode.deviceNotSecure));
    }
    try {
      // clear invalidates the old generation synchronously, before storage cleanup completes.
      final cleanup = _session.clear();
      final generation = _session.generation;
      await cleanup;
      return generation == _session.generation
          ? Right(generation)
          : const Left(Failure(FailureCode.unauthorized));
    } catch (error) {
      AppLogger.error('Sign-in preparation failed', error: error);
      return const Left(Failure(FailureCode.storage));
    }
  }

  @override
  FutureResult<Unit> establish(SessionTokens tokens, int generation) async {
    try {
      if (!await _session.save(tokens, generation)) {
        return const Left(Failure(FailureCode.unauthorized));
      }
      return Right(unit);
    } catch (error) {
      AppLogger.error('Session storage failed', error: error);
      return const Left(Failure(FailureCode.storage));
    }
  }
}
