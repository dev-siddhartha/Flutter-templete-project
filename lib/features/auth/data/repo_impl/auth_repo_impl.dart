import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/features/auth/domain/repo/auth_repo.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: AuthRepo)
class AuthRepoImpl implements AuthRepo {
  AuthRepoImpl(this._network);
  final NetworkService _network;

  @override
  FutureResult<JsonMap> loginUser({
    required String username,
    required String password,
  }) => _network.apiRequest(
    endpoint: 'auth/login',
    method: RequestMethod.post,
    requiresAuth: false,
    data: {'username': username, 'password': password},
  );

  @override
  FutureResult<JsonMap> refreshSession({required String refreshToken}) =>
      _network.apiRequest(
        endpoint: 'auth/refresh',
        method: RequestMethod.post,
        requiresAuth: false,
        data: {'refreshToken': refreshToken},
      );

  @override
  FutureResult<JsonMap> logout({required SessionTokens tokens}) =>
      _network.apiRequest(
        endpoint: 'auth/logout',
        method: RequestMethod.post,
        requiresAuth: false,
        bearerToken: tokens.accessToken,
        data: {'refreshToken': tokens.refreshToken},
      );
}
