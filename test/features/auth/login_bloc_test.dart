import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/session/sign_in_session.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/features/auth/domain/auth_repository.dart';
import 'package:flutter_template/features/auth/presentation/bloc/login_bloc/login_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _AuthRepository extends Mock implements AuthRepository {}

class _SignInSession extends Mock implements SignInSession {}

final _response = Right<Failure, SessionTokens>(
  SessionTokens(
    accessToken: 'example-access',
    refreshToken: 'example-refresh',
    expiresAt: DateTime.utc(2100),
  ),
);

void main() {
  late _AuthRepository repo;
  late _SignInSession session;
  const event = LoginUserEvent(username: 'example', password: 'example');

  setUpAll(
    () => registerFallbackValue(
      SessionTokens(
        accessToken: 'sample',
        refreshToken: 'sample',
        expiresAt: DateTime.utc(2100),
      ),
    ),
  );
  setUp(() {
    repo = _AuthRepository();
    session = _SignInSession();
    when(() => session.beginSignIn()).thenAnswer((_) async => const Right(1));
    when(
      () => session.establish(any(), 1),
    ).thenAnswer((_) async => Right(unit));
  });

  void respond(Result<SessionTokens> result) {
    when(
      () => repo.loginUser(username: event.username, password: event.password),
    ).thenAnswer((_) async => result);
  }

  final loading = isA<LoginState>().having(
    (state) => state.loginState,
    'state',
    isA<NormalLoadingState<bool>>(),
  );
  final success = isA<LoginState>().having(
    (state) => state.loginState,
    'state',
    isA<NormalSuccessState<bool>>(),
  );
  Matcher failure(FailureCode code) => isA<LoginState>().having(
    (state) => state.loginState.failure?.code,
    'failure',
    code,
  );

  blocTest<LoginBloc, LoginState>(
    'interprets success and establishes a session before emitting success',
    build: () {
      respond(_response);
      return LoginBloc(repo, session);
    },
    act: (bloc) => bloc.add(event),
    expect: () => [loading, success],
    verify: (_) => verify(() => session.establish(any(), 1)).called(1),
  );

  test(
    'shared login bloc accepts a new attempt after a prior success',
    () async {
      respond(_response);
      final bloc = LoginBloc(repo, session);
      final firstSuccess = bloc.stream.firstWhere(
        (state) => state.loginState is NormalSuccessState<bool>,
      );
      bloc.add(event);
      await firstSuccess;

      final secondSuccess = bloc.stream.firstWhere(
        (state) => state.loginState is NormalSuccessState<bool>,
      );
      bloc.add(event);
      await secondSuccess;

      verify(
        () =>
            repo.loginUser(username: event.username, password: event.password),
      ).called(2);
      await bloc.close();
    },
  );

  test('login route reset clears a previous result', () async {
    respond(_response);
    final bloc = LoginBloc(repo, session);
    final firstSuccess = bloc.stream.firstWhere(
      (state) => state.loginState is NormalSuccessState<bool>,
    );
    bloc.add(event);
    await firstSuccess;

    final reset = bloc.stream.firstWhere(
      (state) => state.loginState is NormalInitialState<bool>,
    );
    bloc.add(const ResetLoginEvent());
    await reset;
    expect(bloc.state.loginState, isA<NormalInitialState<bool>>());
    await bloc.close();
  });

  blocTest<LoginBloc, LoginState>(
    'maps 401 transport failure to invalid credentials',
    build: () {
      respond(const Left(Failure(FailureCode.unauthorized)));
      return LoginBloc(repo, session);
    },
    act: (bloc) => bloc.add(event),
    expect: () => [loading, failure(FailureCode.invalidCredentials)],
    verify: (_) => verifyNever(() => session.establish(any(), any())),
  );

  blocTest<LoginBloc, LoginState>(
    'refuses malformed token responses',
    build: () {
      respond(const Left(Failure(FailureCode.invalidResponse)));
      return LoginBloc(repo, session);
    },
    act: (bloc) => bloc.add(event),
    expect: () => [loading, failure(FailureCode.invalidResponse)],
    verify: (_) => verifyNever(() => session.establish(any(), any())),
  );

  blocTest<LoginBloc, LoginState>(
    'session storage failure prevents login success',
    build: () {
      respond(_response);
      when(
        () => session.establish(any(), 1),
      ).thenAnswer((_) async => const Left(Failure(FailureCode.storage)));
      return LoginBloc(repo, session);
    },
    act: (bloc) => bloc.add(event),
    expect: () => [loading, failure(FailureCode.storage)],
  );

  blocTest<LoginBloc, LoginState>(
    'invalid credentials input is refused before transport',
    build: () => LoginBloc(repo, session),
    act: (bloc) =>
        bloc.add(const LoginUserEvent(username: '', password: 'example')),
    expect: () => [loading, failure(FailureCode.invalidInput)],
    verify: (_) => verifyZeroInteractions(repo),
  );

  blocTest<LoginBloc, LoginState>(
    'failed session preparation prevents sending credentials',
    build: () {
      when(
        () => session.beginSignIn(),
      ).thenAnswer((_) async => const Left(Failure(FailureCode.storage)));
      return LoginBloc(repo, session);
    },
    act: (bloc) => bloc.add(event),
    expect: () => [loading, failure(FailureCode.storage)],
    verify: (_) => verifyZeroInteractions(repo),
  );

  test('a duplicate submit while pending makes one request', () async {
    final pending = Completer<Result<SessionTokens>>();
    when(
      () => repo.loginUser(username: event.username, password: event.password),
    ).thenAnswer((_) => pending.future);
    final bloc = LoginBloc(repo, session);
    final loading = bloc.stream.firstWhere(
      (state) => state.loginState is NormalLoadingState<bool>,
    );
    bloc.add(event);
    await loading;
    bloc.add(event);
    await Future<void>.delayed(Duration.zero);
    final done = bloc.stream.firstWhere(
      (state) => state.loginState is NormalSuccessState<bool>,
    );
    pending.complete(_response);
    await done;
    verify(
      () => repo.loginUser(username: event.username, password: event.password),
    ).called(1);
    verify(() => session.establish(any(), 1)).called(1);
    await bloc.close();
  });
}
