import 'package:flutter_template/core/extensions/base_api_extension.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/model/pagination_model.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:fpdart/fpdart.dart';

extension ResponseDecoder on FutureResult<JsonMap> {
  FutureResult<T> decodeObject<T>(T? Function(JsonMap) fromJson) =>
      _decode((json) => successDataOnMap(data: json, fromJson: fromJson));

  FutureResult<List<T>> decodeList<T>(T? Function(JsonMap) fromJson) =>
      _decode((json) => successDataOnList(data: json, fromJson: fromJson));

  FutureResult<PaginationModel<T>> decodePage<T>(
    T? Function(JsonMap) fromJson,
  ) => _decode(
    (json) => successDataOnMap(
      data: json,
      fromJson: (body) => PaginationModel.fromJson<T>(body, fromJson),
    ),
  );

  FutureResult<T> _decode<T>(T? Function(JsonMap) decode) async =>
      (await this).flatMap((json) {
        try {
          final value = decode(json);
          if (value != null) return Right(value);
        } catch (error) {
          AppLogger.error('API response decoding failed', error: error);
        }
        return const Left(Failure(FailureCode.invalidResponse));
      });
}
