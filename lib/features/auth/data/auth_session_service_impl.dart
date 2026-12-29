import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:flutter_template/features/auth/domain/auth_repository.dart';
import 'package:flutter_template/features/auth/domain/auth_session_service.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: AuthSessionService)
class AuthSessionServiceImpl implements AuthSessionService {
  AuthSessionServiceImpl(this._auth, this._session);

  final AuthRepository _auth;
  final SessionStore _session;

  /// How long startup waits for the server before opening the app.
  @visibleForTesting
  Duration restoreWait = const Duration(seconds: 5);

  FutureResult<Unit>? _refreshing;
  int? _refreshGeneration;

  @override
  FutureResult<Unit> restoreSession() async {
    final generation = _session.generation;
    final result = await refreshSession().timeout(
      restoreWait,
      onTimeout: () => const Left(Failure(FailureCode.timeout)),
    );
    // A refusal has already cleared the session, which makes this a no-op.
    if (result.isLeft()) _session.openUnconfirmed(generation);
    return result;
  }

  /// One refresh at a time: the server may accept a refresh token only once, and
  /// a request can start while the refresh from startup is still running.
  @override
  FutureResult<Unit> refreshSession() {
    final generation = _session.generation;
    final active = _refreshing;
    if (active != null && _refreshGeneration == generation) return active;
    final future = _refresh();
    _refreshing = future;
    _refreshGeneration = generation;
    return future.whenComplete(() {
      if (identical(_refreshing, future)) _refreshing = null;
    });
  }

  FutureResult<Unit> _refresh() async {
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
        // The response body can replace the code, so the HTTP status decides.
        final refused =
            failure.statusCode == 401 ||
            const {
              FailureCode.unauthorized,
              FailureCode.forbidden,
              FailureCode.invalidInput,
              FailureCode.invalidResponse,
            }.contains(failure.code);
        if (refused) {
          await clearSession();
        }
        return Left(failure);
      },
      (tokens) async {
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
    return cleanupFailed ? const Left(Failure(FailureCode.storage)) : result;
  }
}
