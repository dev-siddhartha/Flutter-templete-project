import 'package:flutter_template/core/type_defs.dart';

abstract interface class ProfileRepo {
  FutureResult<JsonMap> getProfile();
}
