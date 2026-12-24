import 'package:flutter_template/core/constants/environment_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  EnvironmentConfig config({
    String appEnvironment = 'dev',
    String baseUrl = 'https://api.example.com/',
    String? thirdPartyBaseUrl,
  }) => EnvironmentConfig.forTesting(
    appEnvironment: appEnvironment,
    baseUrl: baseUrl,
    thirdPartyBaseUrl: thirdPartyBaseUrl,
  );

  test('accepts HTTPS flavor settings', () {
    final settings = config();

    expect(settings.appEnvironment, 'dev');
    expect(settings.baseUrl, Uri.parse('https://api.example.com/'));
    expect(settings.thirdPartyBaseUrl, isNull);
  });

  test('accepts an optional HTTPS third-party base URL', () {
    final settings = config(
      thirdPartyBaseUrl: 'https://identity.example.com/v1/',
    );

    expect(
      settings.thirdPartyBaseUrl,
      Uri.parse('https://identity.example.com/v1/'),
    );
  });

  test('runtime configuration fails closed when defines are absent', () {
    expect(EnvironmentConfig.new, throwsFormatException);
  });

  test('rejects an unknown flavor and insecure or malformed API origins', () {
    expect(() => config(appEnvironment: 'local'), throwsFormatException);
    expect(
      () => config(baseUrl: 'http://api.example.com/'),
      throwsFormatException,
    );
    expect(
      () => config(baseUrl: 'https://user:pass@api.example.com/'),
      throwsFormatException,
    );
    expect(() => config(baseUrl: 'not a URL'), throwsFormatException);
    expect(
      () => config(thirdPartyBaseUrl: 'http://identity.example.com/'),
      throwsFormatException,
    );
    expect(
      () => config(thirdPartyBaseUrl: 'https://user@identity.example.com/'),
      throwsFormatException,
    );
    expect(
      () => config(thirdPartyBaseUrl: 'https://identity.example.com/?token=x'),
      throwsFormatException,
    );
  });
}
