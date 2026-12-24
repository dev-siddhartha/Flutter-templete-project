import 'package:equatable/equatable.dart';
import 'package:flutter_template/core/type_defs.dart';

class ProfileModel extends Equatable {
  const ProfileModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
  });
  final int id;
  final String firstName;
  final String lastName;
  final String email;

  static ProfileModel? fromJson(JsonMap json) {
    if (json case {
      'id': final int id,
      'firstName': final String first,
      'lastName': final String last,
      'email': final String email,
    }) {
      return ProfileModel(
        id: id,
        firstName: first,
        lastName: last,
        email: email,
      );
    }
    return null;
  }

  @override
  List<Object?> get props => [id, firstName, lastName, email];

  @override
  bool get stringify => false;
}
