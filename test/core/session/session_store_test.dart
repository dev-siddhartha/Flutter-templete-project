import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/constants/secured_storage_keys.dart';
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_service.dart';
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Storage extends Mock implements SecureStorageService {}

class _Preferences extends Mock implements SharedPrefsService {}

void main() {
  late _Storage storage;
  late SessionStore session;
  late Map<String, String> values;
  final tokens = SessionTokens(
    accessToken: 'example-access',
    refreshToken: 'example-refresh',
    expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 10)),
  );
  setUp(() {
    storage = _Storage();
    values = {};
    final prefs = _Preferences();
    when(
      () => prefs.removeKey(key: any(named: 'key')),
    ).thenAnswer((_) async {});
    when(
      () => storage.readSecureData(key: any(named: 'key')),
    ).thenAnswer((call) async => values[call.namedArguments[#key]]);
    when(
      () => storage.writeSecureData(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((call) async {
      values[call.namedArguments[#key] as String] =
          call.namedArguments[#value] as String;
    });
    when(() => storage.deleteSecureData(key: any(named: 'key'))).thenAnswer((
      call,
    ) async {
      values.remove(call.namedArguments[#key]);
    });
    session = SessionStore(storage, prefs);
  });
  tearDown(() => session.dispose());
  test('no stored tokens means signed out', () async {
    await session.load();
    expect(session.isSignedIn, isFalse);
  });
  test('saved session requires a valid expiry and clears on logout', () async {
    expect(await session.save(tokens, session.generation), isTrue);
    expect(session.isSignedIn, isTrue);
    expect(values.containsKey(SecureStorageKeys.session), isTrue);
    await session.clear();
    expect(session.isSignedIn, isFalse);
    expect(values.containsKey(SecureStorageKeys.session), isFalse);
  });
  test('a response from a prior session cannot restore access', () async {
    final generation = session.generation;
    await session.clear();
    expect(await session.save(tokens, generation), isFalse);
    expect(session.isSignedIn, isFalse);
  });
  test('token response without expiration or malformed tokens is refused', () {
    expect(
      SessionTokens.fromResponse({'accessToken': 'x', 'refreshToken': 'y'}),
      isNull,
    );
    expect(
      SessionTokens.fromResponse({
        'accessToken': 7,
        'refreshToken': 'y',
        'expiresIn': 60,
      }),
      isNull,
    );
    expect(
      SessionTokens.fromResponse({
        'accessToken': 'x',
        'refreshToken': 'y',
        'expiresIn': -1,
      }),
      isNull,
    );
  });
  test('unreadable security storage throws and grants no access', () async {
    when(
      () => storage.readSecureData(key: SecureStorageKeys.session),
    ).thenThrow(StateError('unreadable'));
    await expectLater(session.load(), throwsStateError);
    expect(session.isSignedIn, isFalse);
  });
}
