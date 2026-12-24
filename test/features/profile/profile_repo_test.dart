import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/features/profile/data/repo_impl/profile_repo_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Network extends Mock implements NetworkService {}

void main() {
  late _Network client;
  late ProfileRepoImpl repository;
  setUp(() {
    client = _Network();
    repository = ProfileRepoImpl(client);
  });
  test('forwards the API envelope unchanged for the bloc', () async {
    const response = Right<Failure, JsonMap>({
      'data': {'id': 1},
    });
    when(
      () => client.apiRequest(endpoint: 'auth/me'),
    ).thenAnswer((_) async => response);
    expect(await repository.getProfile(), same(response));
  });
  test('forwards the transport failure unchanged for the bloc', () async {
    const response = Left<Failure, JsonMap>(Failure(FailureCode.offline));
    when(
      () => client.apiRequest(endpoint: 'auth/me'),
    ).thenAnswer((_) async => response);
    expect(await repository.getProfile(), same(response));
  });
}
