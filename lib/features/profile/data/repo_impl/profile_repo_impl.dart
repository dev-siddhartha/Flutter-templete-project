import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/features/profile/domain/repo/profile_repo.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ProfileRepo)
class ProfileRepoImpl implements ProfileRepo {
  ProfileRepoImpl(this._network);
  final NetworkService _network;

  @override
  FutureResult<JsonMap> getProfile() =>
      _network.apiRequest(endpoint: 'auth/me');
}
