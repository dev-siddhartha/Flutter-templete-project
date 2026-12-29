import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_template/core/services/api_service/api_service.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/features/profile/domain/profile.dart';
import 'package:flutter_template/features/profile/domain/profile_repository.dart';
import 'package:injectable/injectable.dart';

part 'profile_event.dart';
part 'profile_state.dart';

@lazySingleton
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc(this._profiles, this._session)
    : _wasSignedIn = _session.isSignedIn,
      super(const ProfileInitial()) {
    on<GetProfileEvent>(_onGetProfileEvent);
    on<ClearProfileEvent>((event, emit) {
      _loadingGeneration = null;
      emit(const ProfileInitial());
    });
    _session.addListener(_onSessionChanged);
  }
  final ProfileRepository _profiles;
  final SessionStore _session;
  bool _wasSignedIn;
  int? _loadingGeneration;

  void _onSessionChanged() {
    final signedIn = _session.isSignedIn;
    if (signedIn == _wasSignedIn) return;
    _wasSignedIn = signedIn;
    if (!signedIn) add(const ClearProfileEvent());
  }

  Future<void> _onGetProfileEvent(
    GetProfileEvent event,
    Emitter<ProfileState> emit,
  ) async {
    if (!_session.isSignedIn) return;
    final generation = _session.generation;
    if (state.detailState is NormalLoadingState<Profile> &&
        _loadingGeneration == generation) {
      return;
    }
    _loadingGeneration = generation;
    final previous = state.detailState.data;
    emit(
      state.copyWith(detailState: NormalLoadingState<Profile>(data: previous)),
    );
    final result = await ApiService.fetchNormalData<Profile>(
      apiCall: _profiles.getProfile,
      previousData: previous,
    );
    if (emit.isDone ||
        generation != _session.generation ||
        !_session.isSignedIn) {
      return;
    }
    _loadingGeneration = null;
    emit(state.copyWith(detailState: result));
  }

  @override
  Future<void> close() {
    _session.removeListener(_onSessionChanged);
    return super.close();
  }
}
