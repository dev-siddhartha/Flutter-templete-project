import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/features/profile/domain/profile.dart';

abstract interface class ProfileRepository {
  FutureResult<Profile> getProfile();
}
