import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';
import 'package:flutter_template/features/auth/domain/service/auth_session_service.dart';
import 'package:flutter_template/features/auth/presentation/bloc/auth_cubit/auth_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _AuthSessionService extends Mock implements AuthSessionService {}

void main() {
  late _AuthSessionService authSession;
  late AuthCubit cubit;

  setUp(() {
    authSession = _AuthSessionService();
    cubit = AuthCubit(authSession);
  });

  tearDown(() => cubit.close());

  test(
    'emits loading then success when local logout and revocation succeed',
    () async {
      when(() => authSession.logout()).thenAnswer((_) async => Right(unit));

      final states = cubit.stream.take(2).toList();
      await cubit.logout();

      expect(await states, [
        isA<NormalLoadingState<Unit>>(),
        isA<NormalSuccessState<Unit>>(),
      ]);
    },
  );

  test('emits the repository failure after local logout completes', () async {
    when(
      () => authSession.logout(),
    ).thenAnswer((_) async => const Left(Failure(FailureCode.offline)));

    final emitted = cubit.stream.take(2).toList();
    await cubit.logout();

    final states = await emitted;
    expect(states.first, isA<NormalLoadingState<Unit>>());
    expect(states.last, isA<NormalFailureState<Unit>>());
    expect(states.last.failure?.code, FailureCode.offline);
  });
}
