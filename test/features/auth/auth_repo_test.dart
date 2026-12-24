import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/features/auth/data/repo_impl/auth_repo_impl.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Network extends Mock implements NetworkService {}

void main() {
  late _Network client;
  late AuthRepoImpl repository;
  setUp(() {
    client = _Network();
    repository = AuthRepoImpl(client);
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

  test('forwards the login response unchanged for the bloc', () async {
    const response = Right<Failure, JsonMap>({
      'data': {'accessToken': 'sample'},
    });
    respond(response);
    final result = await repository.loginUser(
      username: 'user',
      password: 'sample',
    );
    expect(result, same(response));
    verify(
      () => client.apiRequest(
        endpoint: 'auth/login',
        method: RequestMethod.post,
        requiresAuth: false,
        data: {'username': 'user', 'password': 'sample'},
      ),
    ).called(1);
  });

  test('forwards the transport failure unchanged for the bloc', () async {
    const response = Left<Failure, JsonMap>(Failure(FailureCode.unauthorized));
    respond(response);
    expect(
      await repository.loginUser(username: 'user', password: 'sample'),
      same(response),
    );
  });

  test('refresh forwards the refresh endpoint response unchanged', () async {
    const response = Right<Failure, JsonMap>({
      'data': {'accessToken': 'next'},
    });
    when(
      () => client.apiRequest(
        endpoint: 'auth/refresh',
        method: RequestMethod.post,
        requiresAuth: false,
        data: {'refreshToken': 'refresh-example'},
      ),
    ).thenAnswer((_) async => response);

    expect(
      await repository.refreshSession(refreshToken: 'refresh-example'),
      same(response),
    );
    verify(
      () => client.apiRequest(
        endpoint: 'auth/refresh',
        method: RequestMethod.post,
        requiresAuth: false,
        data: {'refreshToken': 'refresh-example'},
      ),
    ).called(1);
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

    expect(await repository.logout(tokens: tokens), same(response));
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
