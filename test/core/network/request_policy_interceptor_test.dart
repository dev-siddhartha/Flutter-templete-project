import 'package:dio/dio.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/network_service/request_policy_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('limits non-stream responses to 25 MiB', () {
    expect(RequestPolicyInterceptor.maximumBytes, 25 * 1024 * 1024);

    final options = RequestOptions(
      path: '/records',
      baseUrl: 'https://api.example.com',
    );
    final token = CancelToken();
    options.cancelToken = token;
    var forwardedReceived = 0;
    options.onReceiveProgress = (received, total) {
      forwardedReceived = received;
    };
    final handler = RequestInterceptorHandler();

    RequestPolicyInterceptor(
      'https://api.example.com',
    ).onRequest(options, handler);

    expect(handler.isCompleted, isTrue);
    options.onReceiveProgress!(RequestPolicyInterceptor.maximumBytes, 0);
    expect(token.isCancelled, isFalse);
    options.onReceiveProgress!(RequestPolicyInterceptor.maximumBytes + 1, 0);

    expect(token.isCancelled, isTrue);
    expect(forwardedReceived, RequestPolicyInterceptor.maximumBytes + 1);
    expect(
      RequestPolicyInterceptor.failureFromDio(token.cancelError!).code,
      FailureCode.invalidResponse,
    );
  });

  test('blocks an origin outside its configured client', () {
    final policy = RequestPolicyInterceptor('https://api.example.com');

    expect(policy.allows(Uri.parse('https://api.example.com/records')), isTrue);
    expect(policy.allows(Uri.parse('http://api.example.com/records')), isFalse);
    expect(
      policy.allows(Uri.parse('https://other.example.com/records')),
      isFalse,
    );
    expect(
      policy.allows(Uri.parse('https://user@api.example.com/records')),
      isFalse,
    );
  });
}
