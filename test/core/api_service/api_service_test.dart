import 'package:fpdart/fpdart.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/api_service/api_service.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';
import 'package:flutter_template/core/services/state/pagination_state.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_test/flutter_test.dart';

String? parse(JsonMap json) => switch (json['name']) {
  final String name => name,
  _ => null,
};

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
        apiCall: () async => Right(body),
        fromJson: parse,
      );
      expect(state, isA<NormalSuccessState<String>>());
      expect(state.data, 'example');
    }
  });

  test('decodes a raw response map without a data envelope', () async {
    final state = await ApiService.fetchNormalData<String>(
      apiCall: () async => const Right({'name': 'raw-response'}),
      fromJson: parse,
    );

    expect(state, isA<NormalSuccessState<String>>());
    expect(state.data, 'raw-response');
  });

  test('malformed object preserves the last good value', () async {
    final state = await ApiService.fetchNormalData<String>(
      apiCall: () async => const Right({
        'data': {'name': 123},
      }),
      fromJson: parse,
      previousData: 'previous',
    );
    expect(state.failure?.code, FailureCode.invalidResponse);
    expect(state.data, 'previous');
  });

  test('empty lists are successful and malformed items are refused', () async {
    final empty = await ApiService.fetchNormalListData<String>(
      apiCall: () async => const Right({'data': <JsonMap>[]}),
      fromJson: parse,
    );
    expect(empty, isA<NormalSuccessState<List<String>>>());
    expect(empty.data, isEmpty);
    final invalid = await ApiService.fetchNormalListData<String>(
      apiCall: () async => const Right({
        'data': [
          {'name': 'valid'},
          {'name': 123},
        ],
      }),
      fromJson: parse,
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
        apiCall: () async => const Right({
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
        fromJson: parse,
        currentState: current,
      );
      expect(success.data, ['first', 'second']);
      expect(success.currentPage, 3);
      expect(success.first, isFalse);
      expect(success.last, isTrue);
      expect(success.pageSize, 10);
      final refused = await ApiService.fetchPaginatedData<String>(
        apiCall: () async => const Left(Failure(FailureCode.offline)),
        fromJson: parse,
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
