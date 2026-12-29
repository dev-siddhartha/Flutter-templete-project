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
          : Uri.parse(_thirdPartyBaseUrl),
      androidExpectedBuildSignature = _androidExpectedBuildSignature,
      iosExpectedBundleId = _iosExpectedBundleId,
      allowEmulator = _allowEmulator,
      allowRootedDevice = _allowRootedDevice {
    _validate(appEnvironment, baseUrl, thirdPartyBaseUrl);
  }

  @visibleForTesting
  factory EnvironmentConfig.forTesting({
    required String appEnvironment,
    required String baseUrl,
    String? thirdPartyBaseUrl,
    String androidExpectedBuildSignature = '',
    String iosExpectedBundleId = '',
    bool allowEmulator = false,
    bool allowRootedDevice = false,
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
      androidExpectedBuildSignature: androidExpectedBuildSignature,
      iosExpectedBundleId: iosExpectedBundleId,
      allowEmulator: allowEmulator,
      allowRootedDevice: allowRootedDevice,
    );
  }

  EnvironmentConfig._({
    required this.appEnvironment,
    required this.baseUrl,
    required this.thirdPartyBaseUrl,
    required this.androidExpectedBuildSignature,
    required this.iosExpectedBundleId,
    required this.allowEmulator,
    required this.allowRootedDevice,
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
  static const _androidExpectedBuildSignature = String.fromEnvironment(
    'android_expected_build_signature',
  );
  static const _iosExpectedBundleId = String.fromEnvironment(
    'ios_expected_bundle_id',
  );
  static const _allowEmulator = bool.fromEnvironment('allow_emulator');
  static const _allowRootedDevice = bool.fromEnvironment('allow_rooted_device');

  final String appEnvironment;
  final Uri baseUrl;

  /// Optional, explicitly trusted HTTPS origin for unauthenticated external APIs.
  final Uri? thirdPartyBaseUrl;

  /// SHA-256 of the signing certificates to accept, separated by commas.
  final String androidExpectedBuildSignature;
  final String iosExpectedBundleId;

  /// Only debug builds use these two. Release builds ignore them.
  final bool allowEmulator;
  final bool allowRootedDevice;
}
