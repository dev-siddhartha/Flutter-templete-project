import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:flutter_template/features/auth/domain/repo/auth_repo.dart';
import 'package:flutter_template/features/auth/domain/service/auth_session_service.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: AuthSessionService)
class AuthSessionServiceImpl implements AuthSessionService {
  AuthSessionServiceImpl(this._auth, this._session);

  final AuthRepo _auth;
  final SessionStore _session;

  @override
  FutureResult<Unit> restoreSession() {
    if (_session.tokens == null) {
      return Future.value(const Left(Failure(FailureCode.unauthorized)));
    }
    return refreshSession();
  }

  @override
  FutureResult<Unit> refreshSession() async {
    final generation = _session.generation;
    final currentTokens = _session.tokens;
    if (currentTokens == null) {
      return const Left(Failure(FailureCode.unauthorized));
    }

    final result = await _auth.refreshSession(
      refreshToken: currentTokens.refreshToken,
    );
    if (generation != _session.generation) {
      return const Left(Failure(FailureCode.unauthorized));
    }

    return result.match(
      (failure) async {
        if ({
          FailureCode.unauthorized,
          FailureCode.forbidden,
          FailureCode.invalidInput,
        }.contains(failure.code)) {
          await clearSession();
        }
        return Left(failure);
      },
      (body) async {
        final tokens = SessionTokens.fromResponse(body);
        if (tokens == null) {
          await clearSession();
          return const Left(Failure(FailureCode.invalidResponse));
        }
        try {
          if (await _session.save(tokens, generation)) return Right(unit);
        } catch (error) {
          AppLogger.error('Session refresh could not be stored', error: error);
          await clearSession();
        }
        return const Left(Failure(FailureCode.storage));
      },
    );
  }

  @override
  Future<void> clearSession() async {
    try {
      await _session.clear();
    } catch (error) {
      AppLogger.error('Session cleanup failed', error: error);
    }
  }

  @override
  FutureResult<Unit> logout() async {
    final tokens = _session.tokens;
    final cleanup = _session.clear();
    var cleanupFailed = false;
    try {
      await cleanup;
    } catch (error) {
      cleanupFailed = true;
      AppLogger.error('Session cleanup failed', error: error);
    }
    if (tokens == null) {
      return cleanupFailed
          ? const Left(Failure(FailureCode.storage))
          : Right(unit);
    }

    final result = await _auth.logout(tokens: tokens);
    return cleanupFailed
        ? const Left(Failure(FailureCode.storage))
        : result.map((_) => unit);
  }
}
