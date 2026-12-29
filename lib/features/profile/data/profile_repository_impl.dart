import 'package:flutter_template/core/services/api_service/response_decoder.dart';
import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/features/profile/data/profile_model.dart';
import 'package:flutter_template/features/profile/domain/profile.dart';
import 'package:flutter_template/features/profile/domain/profile_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ProfileRepository)
class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._network);
  final NetworkService _network;

  @override
  FutureResult<Profile> getProfile() => _network
      .apiRequest(endpoint: 'auth/me')
      .decodeObject((json) => ProfileModel.fromJson(json)?.toEntity());
}
