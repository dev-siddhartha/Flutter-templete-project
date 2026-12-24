import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/extensions/base_api_extension.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/session/sign_in_session.dart';
import 'package:flutter_template/features/auth/domain/repo/auth_repo.dart';
import 'package:injectable/injectable.dart';

part 'login_event.dart';
part 'login_state.dart';

@lazySingleton
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc(this._auth, this._session) : super(const LoginInitial()) {
    on<LoginUserEvent>(_loginUser);
    on<ResetLoginEvent>((event, emit) => emit(const LoginInitial()));
  }
  final AuthRepo _auth;
  final SignInSession _session;

  Future<void> _loginUser(
    LoginUserEvent event,
    Emitter<LoginState> emit,
  ) async {
    if (state.loginState is NormalLoadingState<bool>) {
      return;
    }
    emit(state.copyWith(loginState: const NormalLoadingState<bool>()));
    if (event.username.trim().isEmpty ||
        event.username.length > 256 ||
        event.password.isEmpty ||
        event.password.length > 1024) {
      emit(
        state.copyWith(
          loginState: const NormalFailureState<bool>(
            failure: Failure(FailureCode.invalidInput),
          ),
        ),
      );
      return;
    }
    final prepared = await _session.beginSignIn();
    if (emit.isDone) return;
    final nextState = await prepared.match(
      (failure) async => NormalFailureState<bool>(failure: failure),
      (generation) => _signIn(event, generation, emit),
    );
    if (emit.isDone) return;
    emit(state.copyWith(loginState: nextState));
  }

  Future<NormalState<bool>> _signIn(
    LoginUserEvent event,
    int generation,
    Emitter<LoginState> emit,
  ) async {
    final result = await _auth.loginUser(
      username: event.username,
      password: event.password,
    );
    if (emit.isDone) return const NormalInitialState<bool>();
    return result.match(
      (failure) async => NormalFailureState<bool>(
        failure: failure.code == FailureCode.unauthorized
            ? const Failure(FailureCode.invalidCredentials)
            : failure,
      ),
      (json) async {
        final tokens = successDataOnMap(
          data: json,
          fromJson: SessionTokens.fromResponse,
        );
        if (tokens == null) {
          return const NormalFailureState<bool>(
            failure: Failure(FailureCode.invalidResponse),
          );
        }
        final established = await _session.establish(tokens, generation);
        return established.fold(
          (failure) => NormalFailureState<bool>(failure: failure),
          (_) => const NormalSuccessState<bool>(data: true),
        );
      },
    );
  }
}
