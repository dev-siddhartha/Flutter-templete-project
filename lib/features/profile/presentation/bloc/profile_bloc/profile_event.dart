part of 'profile_bloc.dart';

sealed class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object> get props => [];
}

final class GetProfileEvent extends ProfileEvent {
  const GetProfileEvent();
}

final class ClearProfileEvent extends ProfileEvent {
  const ClearProfileEvent();
}
