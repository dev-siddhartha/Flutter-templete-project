import 'package:fpdart/fpdart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';
import 'package:flutter_template/features/auth/domain/service/auth_session_service.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class AuthCubit extends Cubit<NormalState<Unit>> {
  AuthCubit(this._authSession) : super(const NormalInitialState<Unit>());
  final AuthSessionService _authSession;

  Future<void> logout() async {
    if (state is NormalLoadingState<Unit>) return;
    emit(const NormalLoadingState<Unit>());
    final result = await _authSession.logout();
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => NormalFailureState<Unit>(failure: failure),
        (_) => const NormalSuccessState<Unit>(data: unit),
      ),
    );
  }
}
