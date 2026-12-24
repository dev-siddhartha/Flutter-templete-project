import 'package:flutter_template/core/services/network_service/api_request_deadline.dart';

import 'package:dio/dio.dart';
import 'package:flutter_template/core/model/failure_model.dart';

class RequestPolicyInterceptor extends Interceptor {
  RequestPolicyInterceptor(this.origin);

  final String origin;

  static const maximumBytes = 25 * 1024 * 1024;

  bool allows(Uri uri) =>
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.origin == origin &&
      uri.userInfo.isEmpty;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!allows(options.uri)) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
          error: FailureCode.requestBlocked,
        ),
        true,
      );
      return;
    }
    if (options.responseType != ResponseType.stream) {
      final token = options.cancelToken ??= CancelToken();
      ApiRequestDeadline.current?.attach(token);
      final progress = options.onReceiveProgress;
      options.onReceiveProgress = (received, total) {
        if (received > maximumBytes || total > maximumBytes) {
          token.cancel(FailureCode.invalidResponse);
        }
        progress?.call(received, total);
      };
    }
    handler.next(options);
  }

  static Failure failureFromDio(DioException error) {
    final status = error.response?.statusCode;
    final cause = error.error;
    final code = cause is FailureCode
        ? cause
        : switch (status) {
            401 => FailureCode.unauthorized,
            403 => FailureCode.forbidden,
            400 => FailureCode.invalidInput,
            _ => switch (error.type) {
              DioExceptionType.connectionTimeout ||
              DioExceptionType.sendTimeout ||
              DioExceptionType.receiveTimeout => FailureCode.timeout,
              DioExceptionType.connectionError => FailureCode.offline,
              DioExceptionType.cancel ||
              DioExceptionType.badCertificate => FailureCode.requestBlocked,
              _ => FailureCode.server,
            },
          };
    final body = error.response?.data;
    if (body is Map) {
      final parsed = Failure.fromJson(Map<String, dynamic>.from(body));
      return parsed.copyWith(
        code: parsed.code == FailureCode.unknown ? code : parsed.code,
        statusCode: status ?? parsed.statusCode,
      );
    }
    return Failure(code, statusCode: status);
  }
}
