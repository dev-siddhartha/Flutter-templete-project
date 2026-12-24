import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/session/sign_in_session_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Store extends Mock implements SessionStore {}

void main() {
  late _Store store;
  late SignInSessionImpl session;
  final tokens = SessionTokens(
    accessToken: 'example',
    refreshToken: 'example',
    expiresAt: DateTime.utc(2100),
  );
  setUp(() {
    store = _Store();
    session = SignInSessionImpl(store);
    when(() => store.clear()).thenAnswer((_) async {});
    when(() => store.generation).thenReturn(1);
  });

  test('prepares and returns the generation for this login attempt', () async {
    expect((await session.beginSignIn()).getOrElse((_) => -1), 1);
    verify(() => store.clear()).called(1);
  });
  test('refuses sign-in when the session generation is stale', () async {
    when(() => store.save(tokens, 1)).thenAnswer((_) async => false);
    expect(
      (await session.establish(
        tokens,
        1,
      )).fold((failure) => failure.code, (_) => null),
      FailureCode.unauthorized,
    );
  });
  test('storage failures are typed without leaking the exception', () async {
    when(() => store.save(tokens, 1)).thenThrow(StateError('storage'));
    expect(
      (await session.establish(
        tokens,
        1,
      )).fold((failure) => failure.code, (_) => null),
      FailureCode.storage,
    );
  });
}
