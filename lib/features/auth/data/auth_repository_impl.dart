import 'package:flutter_template/core/services/api_service/response_decoder.dart';
import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/features/auth/domain/auth_repository.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._network);
  final NetworkService _network;

  @override
  FutureResult<SessionTokens> loginUser({
    required String username,
    required String password,
  }) => _network
      .apiRequest(
        endpoint: 'auth/login',
        method: RequestMethod.post,
        requiresAuth: false,
        data: {'username': username, 'password': password},
      )
      .decodeObject(SessionTokens.fromResponse);

  @override
  FutureResult<SessionTokens> refreshSession({required String refreshToken}) =>
      _network
          .apiRequest(
            endpoint: 'auth/refresh',
            method: RequestMethod.post,
            requiresAuth: false,
            data: {'refreshToken': refreshToken},
          )
          .decodeObject(SessionTokens.fromResponse);

  @override
  FutureResult<Unit> logout({required SessionTokens tokens}) => _network
      .apiRequest(
        endpoint: 'auth/logout',
        method: RequestMethod.post,
        requiresAuth: false,
        bearerToken: tokens.accessToken,
        data: {'refreshToken': tokens.refreshToken},
      )
      .then((result) => result.map((_) => unit));
}
