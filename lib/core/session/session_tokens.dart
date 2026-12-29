import 'dart:convert';
import 'dart:math';

import 'package:flutter_template/core/type_defs.dart';

class SessionTokens {
  const SessionTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });
  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;
  bool get isExpired => !expiresAt.isAfter(DateTime.now().toUtc());

  /// A longer access token is refreshed after a day instead of being trusted.
  static const _maxAccessSeconds = 86400;

  static SessionTokens? fromResponse(Object? value) {
    if (value is! JsonMap) return null;
    final nested = value['data'];
    final json = nested is JsonMap ? nested : value;
    final access = json['accessToken'];
    final refresh = json['refreshToken'];
    if (access is! String ||
        access.isEmpty ||
        refresh is! String ||
        refresh.isEmpty) {
      return null;
    }
    final seconds = json['expiresIn'] ?? json['expires_in'];
    DateTime? expiry;
    if (seconds is int && seconds > 0) {
      expiry = DateTime.now().toUtc().add(
        Duration(seconds: min(seconds, _maxAccessSeconds)),
      );
    } else if (seconds == null) {
      try {
        final parts = access.split('.');
        if (parts.length != 3) return null;
        final claims = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
        );
        if (claims is JsonMap && claims['exp'] is int) {
          expiry = DateTime.fromMillisecondsSinceEpoch(
            (claims['exp'] as int) * 1000,
            isUtc: true,
          );
        }
      } on FormatException {
        return null;
      } on ArgumentError {
        return null;
      }
    }
    if (expiry == null || !expiry.isAfter(DateTime.now().toUtc())) return null;
    return SessionTokens(
      accessToken: access,
      refreshToken: refresh,
      expiresAt: expiry,
    );
  }

  static SessionTokens? fromStorage(Object? value) {
    if (value case {
      'version': 1,
      'accessToken': final String access,
      'refreshToken': final String refresh,
      'expiresAt': final String expiry,
    }) {
      final date = DateTime.tryParse(expiry);
      if (access.isNotEmpty && refresh.isNotEmpty && date != null) {
        return SessionTokens(
          accessToken: access,
          refreshToken: refresh,
          expiresAt: date,
        );
      }
    }
    return null;
  }

  JsonMap toStorage() => {
    'version': 1,
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'expiresAt': expiresAt.toIso8601String(),
  };
}
