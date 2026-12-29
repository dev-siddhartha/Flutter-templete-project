import 'dart:async';
import 'dart:convert';

import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service.dart';
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_service.dart';
import 'package:flutter_template/features/auth/data/auth_session_service_impl.dart';
import 'package:flutter_template/features/auth/domain/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Storage extends Mock implements SecureStorageService {}

class _Preferences extends Mock implements SharedPrefsService {}

class _AuthRepository extends Mock implements AuthRepository {}

void main() {
  late _Storage storage;
  late _Preferences preferences;
  late _AuthRepository auth;
  late SessionStore session;
  late AuthSessionServiceImpl service;

  setUp(() async {
    storage = _Storage();
    preferences = _Preferences();
    auth = _AuthRepository();
    when(
      () => storage.writeSecureData(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => storage.deleteSecureData(key: any(named: 'key')),
    ).thenAnswer((_) async {});
    when(
      () => preferences.removeKey(key: any(named: 'key')),
    ).thenAnswer((_) async {});
    session = SessionStore(storage, preferences);
    await session.save(
      SessionTokens(
        accessToken: 'old-access',
        refreshToken: 'old-refresh',
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 5)),
      ),
      session.generation,
    );
    service = AuthSessionServiceImpl(auth, session);
  });

  tearDown(() => session.dispose());

  test(
    'refresh persists validated tokens returned by the repository',
    () async {
      when(() => auth.refreshSession(refreshToken: 'old-refresh')).thenAnswer(
        (_) async => Right(
          SessionTokens(
            accessToken: 'new-access',
            refreshToken: 'new-refresh',
            expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 10)),
          ),
        ),
      );

      expect((await service.refreshSession()).isRight(), isTrue);
      expect(session.tokens?.accessToken, 'new-access');
      expect(session.tokens?.refreshToken, 'new-refresh');
    },
  );

  test('invalid refresh response clears the current session', () async {
    when(
      () => auth.refreshSession(refreshToken: 'old-refresh'),
    ).thenAnswer((_) async => const Left(Failure(FailureCode.invalidResponse)));

    final result = await service.refreshSession();

    expect(
      result.fold<FailureCode>(
        (failure) => failure.code,
        (_) => FailureCode.unknown,
      ),
      FailureCode.invalidResponse,
    );
    expect(session.tokens, isNull);
    expect(session.isSignedIn, isFalse);
  });

  test('temporary refresh failure keeps the current session', () async {
    when(
      () => auth.refreshSession(refreshToken: 'old-refresh'),
    ).thenAnswer((_) async => const Left(Failure(FailureCode.offline)));

    final result = await service.refreshSession();

    expect(
      result.fold<FailureCode>(
        (failure) => failure.code,
        (_) => FailureCode.unknown,
      ),
      FailureCode.offline,
    );
    expect(session.tokens?.refreshToken, 'old-refresh');
  });

  group('restoring a stored session', () {
    late SessionStore stored;
    late AuthSessionServiceImpl restoring;

    setUp(() async {
      when(
        () => storage.readSecureData(key: any(named: 'key')),
      ).thenAnswer((_) async => jsonEncode(session.tokens!.toStorage()));
      stored = SessionStore(storage, preferences);
      await stored.load();
      restoring = AuthSessionServiceImpl(auth, stored)
        ..restoreWait = const Duration(milliseconds: 20);
    });
    tearDown(() => stored.dispose());

    When<FutureResult<SessionTokens>> refresh() =>
        when(() => auth.refreshSession(refreshToken: 'old-refresh'));

    test('opens it unconfirmed when the server cannot answer', () async {
      for (final code in [
        FailureCode.offline,
        FailureCode.timeout,
        FailureCode.server,
      ]) {
        refresh().thenAnswer((_) async => Left(Failure(code)));
        expect((await restoring.restoreSession()).isLeft(), isTrue);
        expect(stored.isSignedIn, isTrue, reason: code.name);
        expect(stored.hasUsableAccessToken, isFalse);
      }
    });

    test('signs out when the server refuses it', () async {
      refresh().thenAnswer(
        (_) async =>
            const Left(Failure(FailureCode.unauthorized, statusCode: 401)),
      );
      await restoring.restoreSession();
      expect(stored.isSignedIn, isFalse);
      expect(stored.tokens, isNull);
    });

    test('a slow server does not hold up the app, and its late answer '
        'still counts', () async {
      for (final accepted in [true, false]) {
        final reply = Completer<Result<SessionTokens>>();
        refresh().thenAnswer((_) => reply.future);
        await restoring.restoreSession();
        expect(stored.isSignedIn, isTrue);

        // A request made meanwhile must not use the refresh token again.
        final request = restoring.refreshSession();
        reply.complete(
          accepted
              ? Right(
                  SessionTokens(
                    accessToken: 'new-access',
                    refreshToken: 'old-refresh',
                    expiresAt: DateTime.now().toUtc().add(
                      const Duration(minutes: 5),
                    ),
                  ),
                )
              : const Left(Failure(FailureCode.unauthorized, statusCode: 401)),
        );
        await request;
        verify(
          () => auth.refreshSession(refreshToken: 'old-refresh'),
        ).called(1);
        expect(stored.isSignedIn, accepted);
        expect(stored.hasUsableAccessToken, accepted);
      }
    });
  });

  test('logout clears local access before calling the repository', () async {
    final tokens = session.tokens!;
    when(() => auth.logout(tokens: tokens)).thenAnswer((_) async {
      expect(session.isSignedIn, isFalse);
      expect(session.tokens, isNull);
      return const Right(unit);
    });

    expect((await service.logout()).isRight(), isTrue);
    verify(() => auth.logout(tokens: tokens)).called(1);
  });

  test(
    'logout remains locally signed out when the server rejects revocation',
    () async {
      final tokens = session.tokens!;
      when(
        () => auth.logout(tokens: tokens),
      ).thenAnswer((_) async => const Left(Failure(FailureCode.offline)));

      final result = await service.logout();

      expect(
        result.fold<FailureCode>(
          (failure) => failure.code,
          (_) => FailureCode.unknown,
        ),
        FailureCode.offline,
      );
      expect(session.tokens, isNull);
      expect(session.isSignedIn, isFalse);
    },
  );
}
