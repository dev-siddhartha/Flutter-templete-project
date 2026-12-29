import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/features/profile/domain/profile.dart';

class ProfileModel {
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

  static ProfileModel? fromJson(JsonMap json) => switch (json) {
    {
      'id': final int id,
      'firstName': final String first,
      'lastName': final String last,
      'email': final String email,
    } =>
      ProfileModel(id: id, firstName: first, lastName: last, email: email),
    _ => null,
  };

  Profile toEntity() =>
      Profile(id: id, firstName: firstName, lastName: lastName, email: email);
}
