import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service.dart';
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_service.dart';
import 'package:flutter_template/features/auth/data/service/auth_session_service_impl.dart';
import 'package:flutter_template/features/auth/domain/repo/auth_repo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Storage extends Mock implements SecureStorageService {}

class _Preferences extends Mock implements SharedPrefsService {}

class _AuthRepo extends Mock implements AuthRepo {}

void main() {
  late _Storage storage;
  late _Preferences preferences;
  late _AuthRepo auth;
  late SessionStore session;
  late AuthSessionServiceImpl service;

  setUp(() async {
    storage = _Storage();
    preferences = _Preferences();
    auth = _AuthRepo();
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
        (_) async => const Right({
          'data': {
            'accessToken': 'new-access',
            'refreshToken': 'new-refresh',
            'expiresIn': 600,
          },
        }),
      );

      expect((await service.refreshSession()).isRight(), isTrue);
      expect(session.tokens?.accessToken, 'new-access');
      expect(session.tokens?.refreshToken, 'new-refresh');
    },
  );

  test('invalid refresh response clears the current session', () async {
    when(() => auth.refreshSession(refreshToken: 'old-refresh')).thenAnswer(
      (_) async => const Right({
        'data': {'accessToken': 'bad'},
      }),
    );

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

  test('logout clears local access before calling the repository', () async {
    final tokens = session.tokens!;
    when(() => auth.logout(tokens: tokens)).thenAnswer((_) async {
      expect(session.isSignedIn, isFalse);
      expect(session.tokens, isNull);
      return const Right({
        'data': {'ok': true},
      });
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
