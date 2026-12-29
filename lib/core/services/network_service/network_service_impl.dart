import 'dart:async';
import 'dart:typed_data';

import 'package:api_request_handler/api_request_handler.dart';
import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_template/core/constants/environment_config.dart';
import 'package:flutter_template/core/images/public_image_download.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:flutter_template/core/services/network_service/request_policy_interceptor.dart';
import 'package:flutter_template/core/services/network_service/api_request_deadline.dart';
import 'package:flutter_template/core/services/network_service/api_interceptor.dart';
import 'package:flutter_template/core/session/session_refresh_handler.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: NetworkService)
class NetworkServiceImpl implements NetworkService {
  NetworkServiceImpl(this._config, this._session);
  final EnvironmentConfig _config;
  final SessionStore _session;
  final Set<String> _thirdPartyClients = {};
  late final Dio _dio;
  late final _policy = RequestPolicyInterceptor(_config.baseUrl.origin);
  late TokenInterceptor _tokenInterceptor;

  static const _timeout = Duration(seconds: 20);

  @override
  Future<void> initializeNetworkService({
    required SessionRefreshHandler sessionHandler,
  }) async {
    _tokenInterceptor = TokenInterceptor(
      session: _session,
      dio: () => _dio,
      refresh: sessionHandler.refreshSession,
      clearSession: sessionHandler.clearSession,
    );
    final base = _config.baseUrl.toString();
    await ApiRequest().initialize(
      baseUrl: base.endsWith('/') ? base : '$base/',
      globalHeaders: {'Accept': 'application/json'},
      interceptors: [_policy, _tokenInterceptor],
      connectTimeout: _timeout,
      receiveTimeout: _timeout,
      sendTimeout: _timeout,
      enableLogging: false,
    );
    _dio = ApiRequest().dio;
    _dio.options.followRedirects = false;
    ApiRequest().configureRetries(retries: 0);
    _session.onAccessExpired = () =>
        unawaited(_tokenInterceptor.refreshSession());
  }

  @override
  FutureResult<JsonMap> apiRequest({
    required String endpoint,
    RequestMethod method = RequestMethod.get,
    Object? data,
    JsonMap? params,
    Map<String, String>? headers,
    String? contentType,
    bool requiresAuth = true,
    bool isThirdParty = false,
    String? thirdPartyBaseUrl,
    String? bearerToken,
  }) async {
    if (data != null && data is! JsonMap && data is! FormData) {
      return const Left(Failure(FailureCode.invalidInput));
    }
    if (data != null && method == RequestMethod.get) {
      return const Left(Failure(FailureCode.invalidInput));
    }
    const reservedHeaders = {
      'authorization',
      'cookie',
      'host',
      'proxy-authorization',
    };
    if (headers?.keys.any(
          (name) => reservedHeaders.contains(name.toLowerCase()),
        ) ??
        false) {
      return const Left(Failure(FailureCode.requestBlocked));
    }
    if (!isThirdParty && thirdPartyBaseUrl != null) {
      return const Left(Failure(FailureCode.requestBlocked));
    }
    if (isThirdParty && requiresAuth) {
      return const Left(Failure(FailureCode.requestBlocked));
    }
    if (bearerToken != null &&
        (bearerToken.isEmpty || requiresAuth || isThirdParty)) {
      return const Left(Failure(FailureCode.requestBlocked));
    }
    final generation = _session.generation;
    final uri = Uri.tryParse(endpoint);
    if (uri == null ||
        uri.hasAuthority ||
        uri.hasScheme ||
        endpoint.startsWith('/')) {
      return const Left(Failure(FailureCode.requestBlocked));
    }
    var clientName = 'consumer';
    if (isThirdParty) {
      final base = _resolveThirdPartyBaseUrl(thirdPartyBaseUrl);
      if (base == null) {
        return const Left(Failure(FailureCode.requestBlocked));
      }
      clientName = _ensureThirdPartyClient(base);
    }
    final result = await _send(
      endpoint,
      method: method,
      data: data,
      params: params,
      headers: headers,
      contentType: contentType,
      token: bearerToken,
      sessionGeneration: requiresAuth ? generation : null,
      clientName: clientName,
    );
    return !requiresAuth || generation == _session.generation
        ? result.map<JsonMap>((body) => {'data': body})
        : const Left(Failure(FailureCode.unauthorized));
  }

  FutureResult<Object?> _send(
    String endpoint, {
    required RequestMethod method,
    Object? data,
    JsonMap? params,
    Map<String, String>? headers,
    String? contentType,
    String? token,
    int? sessionGeneration,
    String clientName = 'consumer',
  }) async {
    try {
      final deadline = ApiRequestDeadline(sessionGeneration: sessionGeneration);
      final Object? body = await deadline.run<Object?>(
        _timeout,
        () => ApiRequest().request(
          endpoint: endpoint,
          method: method,
          data: data,
          params: params,
          headers: {
            ...?headers,
            if (token != null) 'Authorization': 'Bearer $token',
          },
          contentType: contentType,
          forceRefresh: true,
          cancelDuplicate: false,
          retries: 0,
          clientName: clientName,
        ),
      );
      final failure = deadline.transportFailure;
      if (failure != null) {
        AppLogger.warning('API request failed: ${failure.code.name}');
        return Left(failure);
      }
      if (body case {'success': false}) {
        final parsed = Failure.fromJson(body as Map<String, dynamic>);
        return Left(
          parsed.copyWith(
            code: parsed.code == FailureCode.unknown
                ? FailureCode.server
                : parsed.code,
          ),
        );
      }
      return Right(body);
    } on TimeoutException {
      return const Left(Failure(FailureCode.timeout));
    } on DioException catch (error) {
      return Left(RequestPolicyInterceptor.failureFromDio(error));
    } catch (error) {
      AppLogger.error('API response processing failed', error: error);
      return const Left(Failure(FailureCode.invalidResponse));
    }
  }

  @visibleForTesting
  void setAdapter(HttpClientAdapter adapter, {String? thirdPartyBaseUrl}) {
    if (thirdPartyBaseUrl == null) {
      _dio.httpClientAdapter = adapter;
      return;
    }
    final base = _resolveThirdPartyBaseUrl(thirdPartyBaseUrl);
    if (base == null) throw ArgumentError.value(thirdPartyBaseUrl);
    ApiRequest().getNamedDio(_ensureThirdPartyClient(base)).httpClientAdapter =
        adapter;
  }

  Uri? _resolveThirdPartyBaseUrl(String? requested) {
    final configured = _config.thirdPartyBaseUrl;
    if (configured == null) return null;
    final base = requested == null ? configured : Uri.tryParse(requested);
    if (base == null ||
        base.scheme != 'https' ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment ||
        base.origin != configured.origin) {
      return null;
    }
    return base;
  }

  String _ensureThirdPartyClient(Uri base) {
    final normalized = base.toString().endsWith('/')
        ? base.toString()
        : '${base.toString()}/';
    final clientName = 'third-party:${Uri.encodeComponent(normalized)}';
    if (_thirdPartyClients.add(clientName)) {
      ApiClient().initializeClient(
        name: clientName,
        baseUrl: normalized,
        globalHeaders: {'Accept': 'application/json'},
        interceptors: [RequestPolicyInterceptor(base.origin)],
        connectTimeout: _timeout,
        receiveTimeout: _timeout,
        sendTimeout: _timeout,
      );
      ApiRequest().getNamedDio(clientName).options.followRedirects = false;
    }
    return clientName;
  }

  @override
  bool allowsPublicImage(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && _policy.allows(uri);
  }

  @override
  FutureResult<PublicImageDownload> loadPublicImage(String url) async {
    if (!allowsPublicImage(url)) {
      return const Left(Failure(FailureCode.requestBlocked));
    }
    final cancel = CancelToken();
    FutureResult<PublicImageDownload> download() async {
      final response = await _dio.get<ResponseBody>(
        url,
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.stream,
          headers: {'Accept': 'image/*'},
        ),
      );
      final type = response.headers.value(Headers.contentTypeHeader);
      final body = response.data;
      if (type == null || !type.startsWith('image/') || body == null) {
        cancel.cancel();
        return const Left(Failure(FailureCode.invalidResponse));
      }
      final control =
          response.headers.value('cache-control')?.toLowerCase() ?? '';
      final directives = control
          .split(',')
          .map((value) => value.trim())
          .toSet();
      if (directives.contains('private') || directives.contains('no-store')) {
        cancel.cancel();
        return const Left(Failure(FailureCode.requestBlocked));
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in body.stream) {
        if (bytes.length + chunk.length >
            RequestPolicyInterceptor.maximumBytes) {
          cancel.cancel();
          return const Left(Failure(FailureCode.invalidResponse));
        }
        bytes.add(chunk);
      }
      var lifetime = const Duration(hours: 24);
      for (final directive in directives) {
        if (directive == 'no-cache') {
          lifetime = Duration.zero;
          break;
        }
        if (directive.startsWith('max-age=')) {
          final seconds = int.tryParse(directive.substring(8));
          if (seconds != null && seconds >= 0 && seconds < lifetime.inSeconds) {
            lifetime = Duration(seconds: seconds);
          }
        }
      }
      return Right(
        PublicImageDownload(
          bytes: bytes.takeBytes(),
          contentType: type,
          validTill: DateTime.now().add(lifetime),
        ),
      );
    }

    try {
      return await download().timeout(
        _timeout,
        onTimeout: () {
          cancel.cancel();
          return const Left(Failure(FailureCode.timeout));
        },
      );
    } on DioException catch (error) {
      AppLogger.warning('Public image request failed: ${error.type.name}');
      return Left(RequestPolicyInterceptor.failureFromDio(error));
    }
  }
}
