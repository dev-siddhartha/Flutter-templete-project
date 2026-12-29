import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Keychain extends Mock implements FlutterSecureStorage {}

void main() {
  late _Keychain keychain;
  late Map<String, String> values;
  late SecureStorageServiceImpl storage;

  void allowReads() => when(
    () => keychain.read(key: any(named: 'key')),
  ).thenAnswer((call) async => values[call.namedArguments[#key]]);
  void failReads() => when(
    () => keychain.read(key: any(named: 'key')),
  ).thenThrow(PlatformException(code: 'locked'));

  setUp(() {
    keychain = _Keychain();
    values = {};
    storage = SecureStorageServiceImpl(keychain);
    allowReads();
    when(() => keychain.readAll()).thenAnswer((_) async => {...values});
    when(
      () => keychain.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((call) async {
      values[call.namedArguments[#key] as String] =
          call.namedArguments[#value] as String;
    });
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('a failed security read throws instead of looking empty', () async {
    failReads();
    await expectLater(
      storage.readSecureDataOrThrow(key: 'session'),
      throwsA(isA<PlatformException>()),
    );
    await expectLater(
      storage.readBoolOrThrow(key: 'flag'),
      throwsA(isA<PlatformException>()),
    );
  });

  test('a missing item is null and an unreadable flag is refused', () async {
    expect(await storage.readSecureDataOrThrow(key: 'session'), isNull);
    values['flag'] = 'yes';
    await expectLater(
      storage.readBoolOrThrow(key: 'flag'),
      throwsFormatException,
    );
  });

  test('a failed write is reported to the caller', () async {
    when(
      () => keychain.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenThrow(PlatformException(code: 'full'));
    await expectLater(
      storage.writeSecureData(key: 'session', value: 'x'),
      throwsA(isA<PlatformException>()),
    );
  });

  test('a read waits for the write before it, even after a failure', () async {
    failReads();
    await expectLater(
      storage.readSecureDataOrThrow(key: 'session'),
      throwsA(isA<PlatformException>()),
    );
    allowReads();
    final write = storage.writeSecureData(key: 'session', value: 'new');
    expect(await storage.readSecureDataOrThrow(key: 'session'), 'new');
    await write;
  });

  test('iOS migration re-saves items once', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    values['session'] = 'example';
    await storage.keepItemsOnDevice();
    await storage.keepItemsOnDevice();
    verify(() => keychain.readAll()).called(1);
    verify(() => keychain.write(key: 'session', value: 'example')).called(1);
    expect(values['session'], 'example');
  });

  test('a failed iOS migration keeps the items and is tried again', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    values['session'] = 'example';
    when(
      () => keychain.write(key: 'session', value: 'example'),
    ).thenThrow(PlatformException(code: 'locked'));
    await storage.keepItemsOnDevice();
    await storage.keepItemsOnDevice();
    verify(() => keychain.readAll()).called(2);
    expect(values['session'], 'example');
  });
}
