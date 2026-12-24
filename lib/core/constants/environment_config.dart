import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Build configuration supplied with `--dart-define-from-file=config_<env>.json`.
///
/// Values in a Flutter application are extractable from the built binary. This
/// configuration is for public endpoints and client settings, never secrets.
@singleton
class EnvironmentConfig {
  EnvironmentConfig()
    : appEnvironment = _appEnvironment,
      baseUrl = Uri.parse(_baseUrl),
      thirdPartyBaseUrl = _thirdPartyBaseUrl.isEmpty
          ? null
          : Uri.parse(_thirdPartyBaseUrl) {
    _validate(appEnvironment, baseUrl, thirdPartyBaseUrl);
  }

  @visibleForTesting
  factory EnvironmentConfig.forTesting({
    required String appEnvironment,
    required String baseUrl,
    String? thirdPartyBaseUrl,
  }) {
    final parsedBaseUrl = Uri.parse(baseUrl);
    final parsedThirdPartyBaseUrl =
        thirdPartyBaseUrl == null || thirdPartyBaseUrl.isEmpty
        ? null
        : Uri.parse(thirdPartyBaseUrl);
    _validate(appEnvironment, parsedBaseUrl, parsedThirdPartyBaseUrl);
    return EnvironmentConfig._(
      appEnvironment: appEnvironment,
      baseUrl: parsedBaseUrl,
      thirdPartyBaseUrl: parsedThirdPartyBaseUrl,
    );
  }

  EnvironmentConfig._({
    required this.appEnvironment,
    required this.baseUrl,
    required this.thirdPartyBaseUrl,
  });

  static void _validate(
    String appEnvironment,
    Uri baseUrl,
    Uri? thirdPartyBaseUrl,
  ) {
    if (!{'dev', 'uat', 'prod'}.contains(appEnvironment) ||
        !_isValidBaseUrl(baseUrl) ||
        (thirdPartyBaseUrl != null && !_isValidBaseUrl(thirdPartyBaseUrl))) {
      throw const FormatException('Invalid environment settings');
    }
  }

  static bool _isValidBaseUrl(Uri uri) =>
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      !uri.hasQuery &&
      !uri.hasFragment;

  static const _appEnvironment = String.fromEnvironment('app_env');
  static const _baseUrl = String.fromEnvironment('base_url');
  static const _thirdPartyBaseUrl = String.fromEnvironment(
    'third_party_base_url',
  );

  final String appEnvironment;
  final Uri baseUrl;

  /// Optional, explicitly trusted HTTPS origin for unauthenticated external APIs.
  final Uri? thirdPartyBaseUrl;
}
