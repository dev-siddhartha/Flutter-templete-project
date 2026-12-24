import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/features/profile/domain/model/profile_model.dart';
import 'package:flutter_template/features/profile/domain/repo/profile_repo.dart';
import 'package:flutter_template/features/profile/presentation/bloc/profile_bloc/profile_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _ProfileRepo extends Mock implements ProfileRepo {}

class _SessionStore extends Mock implements SessionStore {}

void main() {
  late _ProfileRepo repo;
  late _SessionStore session;
  late bool signedIn;
  late int generation;
  VoidCallback? sessionListener;
  const model = ProfileModel(
    id: 1,
    firstName: 'Example',
    lastName: 'User',
    email: 'user@example.com',
  );
  const response = Right<Failure, JsonMap>({
    'data': {
      'id': 1,
      'firstName': 'Example',
      'lastName': 'User',
      'email': 'user@example.com',
    },
  });
  setUpAll(() => registerFallbackValue(() {}));
  setUp(() {
    repo = _ProfileRepo();
    session = _SessionStore();
    signedIn = true;
    generation = 1;
    sessionListener = null;
    when(() => session.isSignedIn).thenAnswer((_) => signedIn);
    when(() => session.generation).thenAnswer((_) => generation);
    when(() => session.addListener(any())).thenAnswer((invocation) {
      sessionListener = invocation.positionalArguments.single as VoidCallback;
    });
    when(() => session.removeListener(any())).thenAnswer((_) {});
  });

  final loading = isA<ProfileState>().having(
    (state) => state.detailState,
    'state',
    isA<NormalLoadingState<ProfileModel>>(),
  );
  Matcher failure(FailureCode code) => isA<ProfileState>().having(
    (state) => state.detailState.failure?.code,
    'failure',
    code,
  );

  blocTest<ProfileBloc, ProfileState>(
    'maps API JSON to a typed profile state',
    build: () {
      when(() => repo.getProfile()).thenAnswer((_) async => response);
      return ProfileBloc(repo, session);
    },
    act: (bloc) => bloc.add(const GetProfileEvent()),
    expect: () => [
      loading,
      isA<ProfileState>().having(
        (state) => state.detailState.data,
        'profile',
        model,
      ),
    ],
  );

  blocTest<ProfileBloc, ProfileState>(
    'malformed profile becomes an invalid response state',
    build: () {
      when(() => repo.getProfile()).thenAnswer(
        (_) async => const Right({
          'data': {'id': '1'},
        }),
      );
      return ProfileBloc(repo, session);
    },
    act: (bloc) => bloc.add(const GetProfileEvent()),
    expect: () => [loading, failure(FailureCode.invalidResponse)],
  );

  blocTest<ProfileBloc, ProfileState>(
    'failed refresh retains the previous profile',
    seed: () =>
        const ProfileStateImpl(detailState: NormalSuccessState(data: model)),
    build: () {
      when(
        () => repo.getProfile(),
      ).thenAnswer((_) async => const Left(Failure(FailureCode.offline)));
      return ProfileBloc(repo, session);
    },
    act: (bloc) => bloc.add(const GetProfileEvent()),
    expect: () => [
      loading,
      isA<ProfileState>()
          .having(
            (state) => state.detailState.failure?.code,
            'failure',
            FailureCode.offline,
          )
          .having((state) => state.detailState.data, 'profile', model),
    ],
  );

  test(
    'clears profile data on logout and rejects a late profile reply',
    () async {
      final bloc = ProfileBloc(repo, session);
      final pending = Completer<Result<JsonMap>>();
      when(() => repo.getProfile()).thenAnswer((_) => pending.future);
      bloc.add(const GetProfileEvent());
      await bloc.stream.firstWhere(
        (state) => state.detailState is NormalLoadingState<ProfileModel>,
      );

      signedIn = false;
      generation++;
      final cleared = bloc.stream.firstWhere(
        (state) => state.detailState is NormalInitialState<ProfileModel>,
      );
      sessionListener!();
      await cleared;
      pending.complete(response);
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.detailState, isA<NormalInitialState<ProfileModel>>());
      await bloc.close();
    },
  );
}
