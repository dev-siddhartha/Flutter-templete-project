import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/network_service/api_request_deadline.dart';
import 'package:flutter_template/core/services/network_service/request_policy_interceptor.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/type_defs.dart';

class TokenInterceptor extends Interceptor {
  TokenInterceptor({
    required this._session,
    required this._dio,
    required FutureResult<Unit> Function() refresh,
    required this._clearSession,
  }) : _performRefresh = refresh;

  final SessionStore _session;
  final Dio Function() _dio;
  final FutureResult<Unit> Function() _performRefresh;
  final Future<void> Function() _clearSession;
  FutureResult<Unit>? _refreshing;
  int? _refreshGeneration;

  static const _generationKey = 'sessionGeneration';
  static const _retriedKey = 'tokenRefreshed';

  FutureResult<Unit> refreshSession() {
    final generation = _session.generation;
    final active = _refreshing;
    if (active != null && _refreshGeneration == generation) return active;
    final future = _performRefresh();
    _refreshing = future;
    _refreshGeneration = generation;
    return future.whenComplete(() {
      if (identical(_refreshing, future)) {
        _refreshing = null;
        _refreshGeneration = null;
      }
    });
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final generation = ApiRequestDeadline.current?.sessionGeneration;
    if (generation == null) {
      handler.next(options);
      return;
    }
    options.extra[_generationKey] = generation;
    if (!_active(options, generation) || _session.tokens == null) {
      handler.reject(_rejected(options, FailureCode.unauthorized), true);
      return;
    }

    if (!_session.hasUsableAccessToken ||
        (_refreshGeneration == generation && _refreshing != null)) {
      final result = await refreshSession();
      final failure = result.fold<Failure?>((failure) => failure, (_) => null);
      if (failure != null) {
        handler.reject(_rejected(options, failure.code), true);
        return;
      }
    }
    final token = _session.tokens?.accessToken;
    if (!_active(options, generation) ||
        !_session.hasUsableAccessToken ||
        token == null) {
      handler.reject(_rejected(options, FailureCode.unauthorized), true);
      return;
    }
    options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final generation = response.requestOptions.extra[_generationKey];
    if (generation is int && !_active(response.requestOptions, generation)) {
      handler.reject(
        _rejected(response.requestOptions, FailureCode.unauthorized),
        true,
      );
      return;
    }
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final generation = options.extra[_generationKey];
    if (err.response?.statusCode != 401 ||
        generation is! int ||
        !_active(options, generation)) {
      _forward(err, handler);
      return;
    }

    final sent = options.headers['Authorization'];
    if (sent is! String) {
      _forward(err, handler);
      return;
    }
    final current = _session.tokens;
    if (options.extra[_retriedKey] == true) {
      if (current != null && sent == 'Bearer ${current.accessToken}') {
        await _clearSession();
      }
      _forward(err, handler);
      return;
    }

    if (current == null || sent == 'Bearer ${current.accessToken}') {
      final result = await refreshSession();
      final failure = result.fold<Failure?>((failure) => failure, (_) => null);
      if (failure != null) {
        ApiRequestDeadline.current?.transportFailure = failure;
        handler.next(err);
        return;
      }
    }
    // A write is never replayed automatically, even after refreshing the session.
    if (!_active(options, generation) ||
        options.method != 'GET' ||
        !_session.hasUsableAccessToken) {
      _forward(err, handler);
      return;
    }

    final retry = options.copyWith(
      extra: {...options.extra, _retriedKey: true},
    );
    try {
      final response = await _dio().fetch<Object?>(retry);
      if (!_active(retry, generation)) {
        _forward(_rejected(retry, FailureCode.unauthorized), handler);
        return;
      }
      handler.resolve(response);
    } on DioException catch (error) {
      _forward(error, handler);
    }
  }

  bool _active(RequestOptions options, int generation) =>
      _session.generation == generation &&
      options.cancelToken?.isCancelled != true;

  DioException _rejected(RequestOptions options, FailureCode code) =>
      DioException(
        requestOptions: options,
        type: DioExceptionType.cancel,
        error: code,
      );

  void _forward(DioException err, ErrorInterceptorHandler handler) {
    ApiRequestDeadline.current?.transportFailure =
        RequestPolicyInterceptor.failureFromDio(err);
    handler.next(err);
  }
}
