import 'package:equatable/equatable.dart';

enum FailureCode {
  unknown,
  offline,
  timeout,
  unauthorized,
  invalidCredentials,
  forbidden,
  invalidResponse,
  invalidInput,
  requestBlocked,
  storage,
  deviceNotSecure,
  server,
}

final class Failure extends Equatable {
  const Failure(
    this.code, {
    this.statusCode,
    this.message,
    this.data,
    this.status,
    this.timestamp,
    this.error,
  });

  final FailureCode code;
  final int? statusCode;
  final String? message;
  final Object? data;
  final bool? status;
  final String? timestamp;
  final FailureError? error;

  Failure copyWith({
    FailureCode? code,
    int? statusCode,
    String? message,
    Object? data,
    bool? status,
    String? timestamp,
    FailureError? error,
  }) => Failure(
    code ?? this.code,
    statusCode: statusCode ?? this.statusCode,
    message: message ?? this.message,
    data: data ?? this.data,
    status: status ?? this.status,
    timestamp: timestamp ?? this.timestamp,
    error: error ?? this.error,
  );

  factory Failure.fromJson(Map<String, dynamic> json) {
    final rawCode = json['code'];
    FailureCode? code;
    if (rawCode is String) {
      for (final value in FailureCode.values) {
        if (value.name == rawCode) {
          code = value;
          break;
        }
      }
    }
    final rawStatusCode = json['status_code'] ?? json['statusCode'];
    final rawError =
        json['error'] ??
        (json['data'] is Map
            ? (json['data'] as Map)['error'] ?? json['data']
            : null);
    return Failure(
      code ?? FailureCode.unknown,
      statusCode: rawStatusCode is int ? rawStatusCode : null,
      message: json['message'] is String ? json['message'] as String : null,
      data: json['data'],
      status: json['status'] is bool ? json['status'] as bool : null,
      timestamp: json['timestamp'] is String
          ? json['timestamp'] as String
          : null,
      error: rawError is Map
          ? FailureError.fromJson(Map<String, dynamic>.from(rawError))
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'status_code': statusCode,
    'message': message,
    'data': data,
    'status': status,
    'timestamp': timestamp,
    'error': error?.toJson(),
    'code': code.name,
  };

  @override
  List<Object?> get props => [
    code,
    statusCode,
    message,
    data,
    status,
    timestamp,
    error,
  ];
}

final class FailureError extends Equatable {
  const FailureError({this.code, this.message, this.errorType, this.requestId});

  final String? code;
  final String? message;
  final String? errorType;
  final String? requestId;

  factory FailureError.fromJson(Map<String, dynamic> json) {
    final rawType = json['errorType'] ?? json['error_type'];
    return FailureError(
      code: json['code'] is String ? json['code'] as String : null,
      message: json['message'] is String ? json['message'] as String : null,
      errorType: rawType is String ? rawType : null,
      requestId: json['requestId'] is String
          ? json['requestId'] as String
          : json['request_id'] is String
          ? json['request_id'] as String
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'code': code,
    'message': message,
    'errorType': errorType,
    'requestId': requestId,
  };

  @override
  List<Object?> get props => [code, message, errorType, requestId];
}
