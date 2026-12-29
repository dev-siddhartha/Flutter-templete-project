import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_template/core/model/failure_model.dart';

class ApiRequestDeadline {
  ApiRequestDeadline({this.sessionGeneration});
  final int? sessionGeneration;
  static final _zoneKey = Object();
  static ApiRequestDeadline? get current =>
      Zone.current[_zoneKey] as ApiRequestDeadline?;

  CancelToken? _token;
  bool _expired = false;
  Failure? transportFailure;

  Future<T> run<T>(Duration timeout, Future<T> Function() request) => runZoned(
    () => request().timeout(
      timeout,
      onTimeout: () {
        _expired = true;
        _token?.cancel(FailureCode.timeout);
        throw TimeoutException('API request deadline exceeded');
      },
    ),
    zoneValues: {_zoneKey: this},
  );

  void attach(CancelToken token) {
    _token = token;
    if (_expired) token.cancel(FailureCode.timeout);
  }
}
