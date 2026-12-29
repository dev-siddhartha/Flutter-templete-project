import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/features/auth/data/auth_repository_impl.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Network extends Mock implements NetworkService {}

void main() {
  late _Network client;
  late AuthRepositoryImpl repository;
  setUp(() {
    client = _Network();
    repository = AuthRepositoryImpl(client);
  });

  void respond(Result<JsonMap> response) {
    when(
      () => client.apiRequest(
        endpoint: 'auth/login',
        method: RequestMethod.post,
        requiresAuth: false,
        data: {'username': 'user', 'password': 'sample'},
      ),
    ).thenAnswer((_) async => response);
  }

  FailureCode? failureOf(Result<Object> result) =>
      result.getLeft().toNullable()?.code;

  test('login returns the session tokens', () async {
    respond(
      const Right({
        'data': {
          'accessToken': 'access-example',
          'refreshToken': 'refresh-example',
          'expiresIn': 600,
        },
      }),
    );
    final tokens = (await repository.loginUser(
      username: 'user',
      password: 'sample',
    )).toNullable();
    expect(tokens?.accessToken, 'access-example');
    expect(tokens?.refreshToken, 'refresh-example');
  });

  test('login refuses an incomplete token response', () async {
    respond(
      const Right({
        'data': {'accessToken': 'sample'},
      }),
    );
    expect(
      failureOf(
        await repository.loginUser(username: 'user', password: 'sample'),
      ),
      FailureCode.invalidResponse,
    );
  });

  test('login returns the transport failure', () async {
    respond(const Left(Failure(FailureCode.unauthorized)));
    expect(
      failureOf(
        await repository.loginUser(username: 'user', password: 'sample'),
      ),
      FailureCode.unauthorized,
    );
  });

  test('refresh returns the new tokens', () async {
    when(
      () => client.apiRequest(
        endpoint: 'auth/refresh',
        method: RequestMethod.post,
        requiresAuth: false,
        data: {'refreshToken': 'refresh-example'},
      ),
    ).thenAnswer(
      (_) async => const Right({
        'data': {
          'accessToken': 'next-access',
          'refreshToken': 'next-refresh',
          'expiresIn': 600,
        },
      }),
    );
    final result = await repository.refreshSession(
      refreshToken: 'refresh-example',
    );
    expect(result.toNullable()?.accessToken, 'next-access');
    expect(result.toNullable()?.refreshToken, 'next-refresh');
  });

  test('logout sends the captured session to the logout endpoint', () async {
    final tokens = SessionTokens(
      accessToken: 'access-example',
      refreshToken: 'refresh-example',
      expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 5)),
    );
    const response = Right<Failure, JsonMap>({
      'data': {'ok': true},
    });
    when(
      () => client.apiRequest(
        endpoint: 'auth/logout',
        method: RequestMethod.post,
        requiresAuth: false,
        bearerToken: 'access-example',
        data: {'refreshToken': 'refresh-example'},
      ),
    ).thenAnswer((_) async => response);

    expect((await repository.logout(tokens: tokens)).isRight(), isTrue);
    verify(
      () => client.apiRequest(
        endpoint: 'auth/logout',
        method: RequestMethod.post,
        requiresAuth: false,
        bearerToken: 'access-example',
        data: {'refreshToken': 'refresh-example'},
      ),
    ).called(1);
  });
}
