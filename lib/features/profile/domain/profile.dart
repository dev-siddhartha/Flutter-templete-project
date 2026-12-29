import 'package:equatable/equatable.dart';

class Profile extends Equatable {
  const Profile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
  });
  final int id;
  final String firstName;
  final String lastName;
  final String email;

  @override
  List<Object?> get props => [id, firstName, lastName, email];

  @override
  bool get stringify => false;
}
