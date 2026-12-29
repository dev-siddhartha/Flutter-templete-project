import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/api_service/api_service.dart';
import 'package:flutter_template/core/services/api_service/response_decoder.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';
import 'package:flutter_template/core/services/state/pagination_state.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_test/flutter_test.dart';

String? parse(JsonMap json) => switch (json['name']) {
  final String name => name,
  _ => null,
};

FutureResult<JsonMap> reply(Result<JsonMap> response) async => response;

void main() {
  test('decodes both flat and nested object envelopes', () async {
    for (final body in [
      {
        'data': {'name': 'example'},
      },
      {
        'data': {
          'data': {'name': 'example'},
        },
      },
    ]) {
      final state = await ApiService.fetchNormalData<String>(
        apiCall: () => reply(Right(body)).decodeObject(parse),
      );
      expect(state, isA<NormalSuccessState<String>>());
      expect(state.data, 'example');
    }
  });

  test('decodes a raw response map without a data envelope', () async {
    final state = await ApiService.fetchNormalData<String>(
      apiCall: () =>
          reply(const Right({'name': 'raw-response'})).decodeObject(parse),
    );

    expect(state, isA<NormalSuccessState<String>>());
    expect(state.data, 'raw-response');
  });

  test('malformed object preserves the last good value', () async {
    final state = await ApiService.fetchNormalData<String>(
      apiCall: () => reply(
        const Right({
          'data': {'name': 123},
        }),
      ).decodeObject(parse),
      previousData: 'previous',
    );
    expect(state.failure?.code, FailureCode.invalidResponse);
    expect(state.data, 'previous');
  });

  test('empty lists are successful and malformed items are refused', () async {
    final empty = await ApiService.fetchNormalData<List<String>>(
      apiCall: () =>
          reply(const Right({'data': <JsonMap>[]})).decodeList(parse),
    );
    expect(empty, isA<NormalSuccessState<List<String>>>());
    expect(empty.data, isEmpty);
    final invalid = await ApiService.fetchNormalData<List<String>>(
      apiCall: () => reply(
        const Right({
          'data': [
            {'name': 'valid'},
            {'name': 123},
          ],
        }),
      ).decodeList(parse),
      previousData: ['previous'],
    );
    expect(invalid.failure?.code, FailureCode.invalidResponse);
    expect(invalid.data, ['previous']);
  });

  test(
    'pagination appends typed data and keeps existing data on refusal',
    () async {
      final current = PaginationSuccessState<String>(
        data: ['first'],
        currentPage: 2,
        lastPage: 2,
        totalRecord: 2,
      );
      final success = await ApiService.fetchPaginatedData<String>(
        apiCall: () => reply(
          const Right({
            'data': {
              'page': {
                'pageNumber': 2,
                'totalPage': 2,
                'totalElement': 2,
                'first': false,
                'last': true,
                'pageSize': 10,
              },
              'data': [
                {'name': 'second'},
              ],
            },
          }),
        ).decodePage(parse),
        currentState: current,
      );
      expect(success.data, ['first', 'second']);
      expect(success.currentPage, 3);
      expect(success.first, isFalse);
      expect(success.last, isTrue);
      expect(success.pageSize, 10);
      final refreshed = await ApiService.fetchPaginatedData<String>(
        apiCall: () => reply(
          const Right({
            'data': {
              'page': {
                'pageNumber': 1,
                'totalPage': 1,
                'totalElement': 1,
                'first': true,
                'last': true,
                'pageSize': 10,
              },
              'data': [
                {'name': 'new'},
              ],
            },
          }),
        ).decodePage(parse),
        currentState: success,
        refresh: true,
      );
      expect(refreshed.data, ['new']);
      final failedRefresh = await ApiService.fetchPaginatedData<String>(
        apiCall: () =>
            reply(const Left(Failure(FailureCode.offline))).decodePage(parse),
        currentState: success,
        refresh: true,
      );
      expect(failedRefresh.data, ['first', 'second']);
      final refused = await ApiService.fetchPaginatedData<String>(
        apiCall: () =>
            reply(const Left(Failure(FailureCode.offline))).decodePage(parse),
        currentState: success,
      );
      expect(refused.failure?.code, FailureCode.offline);
      expect(refused.data, ['first', 'second']);
      expect(refused.first, success.first);
      expect(refused.last, success.last);
      expect(refused.pageSize, success.pageSize);
    },
  );
}
