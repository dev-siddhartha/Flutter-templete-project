import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';

typedef JsonMap = Map<String, dynamic>;
typedef Result<T> = Either<Failure, T>;
typedef FutureResult<T> = Future<Result<T>>;
