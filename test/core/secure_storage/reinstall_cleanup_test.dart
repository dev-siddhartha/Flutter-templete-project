import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_template/core/constants/shared_prefs_keys.dart';
import 'package:flutter_template/core/utils/secure_storage/reinstall_cleanup.dart';
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service.dart';
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _Storage extends Mock implements SecureStorageService {}

class _Preferences extends Mock implements SharedPrefsService {}

class _Paths extends PathProviderPlatform {
  _Paths(this.path);
  final String path;
  @override
  Future<String?> getApplicationSupportPath() async => path;
}

void main() {
  const key = SharedPrefsKeys.hasLaunchedBefore;
  late _Storage storage;
  late _Preferences preferences;
  late Directory directory;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    storage = _Storage();
    preferences = _Preferences();
    directory = Directory.systemTemp.createTempSync('reinstall');
    PathProviderPlatform.instance = _Paths(directory.path);
    when(() => preferences.getBool(key: key)).thenReturn(null);
    when(
      () => preferences.setBool(key: key, value: true),
    ).thenAnswer((_) async {});
    when(storage.deleteAllSecureData).thenAnswer((_) async {});
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    directory.deleteSync(recursive: true);
  });

  Future<void> run() => ReinstallCleanup(preferences, storage).run();

  test('a new install clears what an earlier one left', () async {
    await run();
    verify(storage.deleteAllSecureData).called(1);
    verify(() => preferences.setBool(key: key, value: true)).called(1);
  });

  test('an update of an older version keeps the session', () async {
    File('${directory.path}/secure.hive').createSync();
    await run();
    verifyNever(storage.deleteAllSecureData);
    verify(() => preferences.setBool(key: key, value: true)).called(1);
  });

  test('later launches and Android clear nothing', () async {
    when(() => preferences.getBool(key: key)).thenReturn(true);
    await run();
    when(() => preferences.getBool(key: key)).thenReturn(null);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await run();
    verifyNever(storage.deleteAllSecureData);
  });

  test('a failed clean-up stops the start and is tried again', () async {
    when(storage.deleteAllSecureData).thenThrow(PlatformException(code: 'x'));
    await expectLater(run(), throwsA(isA<PlatformException>()));
    verifyNever(() => preferences.setBool(key: key, value: true));
  });
}
