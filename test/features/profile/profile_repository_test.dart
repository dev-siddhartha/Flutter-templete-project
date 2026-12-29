import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/features/profile/data/profile_repository_impl.dart';
import 'package:flutter_template/features/profile/domain/profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Network extends Mock implements NetworkService {}

void main() {
  late _Network client;
  late ProfileRepositoryImpl repository;
  setUp(() {
    client = _Network();
    repository = ProfileRepositoryImpl(client);
  });

  void respond(Result<JsonMap> response) => when(
    () => client.apiRequest(endpoint: 'auth/me'),
  ).thenAnswer((_) async => response);

  test('converts the API response to an entity', () async {
    respond(
      const Right({
        'data': {
          'id': 1,
          'firstName': 'Example',
          'lastName': 'User',
          'email': 'user@example.com',
          'unknownField': true,
        },
      }),
    );
    expect(
      (await repository.getProfile()).toNullable(),
      const Profile(
        id: 1,
        firstName: 'Example',
        lastName: 'User',
        email: 'user@example.com',
      ),
    );
  });
  test('refuses a malformed profile', () async {
    respond(
      const Right({
        'data': {'id': '1'},
      }),
    );
    expect(
      (await repository.getProfile()).getLeft().toNullable()?.code,
      FailureCode.invalidResponse,
    );
  });
  test('returns the transport failure', () async {
    respond(const Left(Failure(FailureCode.offline)));
    expect(
      (await repository.getProfile()).getLeft().toNullable()?.code,
      FailureCode.offline,
    );
  });
}
