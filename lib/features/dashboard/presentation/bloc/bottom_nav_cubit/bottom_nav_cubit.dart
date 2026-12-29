import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/features/dashboard/presentation/dashboard_constants.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class BottomNavCubit extends Cubit<List<String>> {
  BottomNavCubit(this._session)
    : _wasSignedIn = _session.isSignedIn,
      super(const [BottomNavString.home]) {
    _session.addListener(_onSessionChanged);
  }

  final SessionStore _session;
  bool _wasSignedIn;

  void _onSessionChanged() {
    final signedIn = _session.isSignedIn;
    if (_wasSignedIn && !signedIn) emit(const [BottomNavString.home]);
    _wasSignedIn = signedIn;
  }

  void updateScreen(String key) {
    if (key == BottomNavString.home) {
      emit(const [BottomNavString.home]);
      return;
    }
    emit(List.unmodifiable([...state.where((tab) => tab != key), key]));
  }

  void goBack() {
    if (state.length > 1) emit(List.unmodifiable(state.take(state.length - 1)));
  }

  @override
  Future<void> close() {
    _session.removeListener(_onSessionChanged);
    return super.close();
  }
}
