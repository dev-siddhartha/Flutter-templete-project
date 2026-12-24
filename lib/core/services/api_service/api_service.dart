import 'package:flutter_template/core/extensions/base_api_extension.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/model/pagination_model.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';
import 'package:flutter_template/core/services/state/pagination_state.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';

class ApiService {
  static Future<NormalState<T>> fetchNormalData<T>({
    required FutureResult<JsonMap> Function() apiCall,
    required T? Function(JsonMap) fromJson,
    T? previousData,
  }) async {
    final response = await apiCall();
    return response.fold(
      (failure) => NormalFailureState<T>(failure: failure, data: previousData),
      (json) {
        try {
          final value = successDataOnMap(data: json, fromJson: fromJson);
          if (value != null) return NormalSuccessState<T>(data: value);
        } catch (error) {
          AppLogger.error('API object decoding failed', error: error);
        }
        return NormalFailureState<T>(
          failure: const Failure(FailureCode.invalidResponse),
          data: previousData,
        );
      },
    );
  }

  static Future<NormalState<List<T>>> fetchNormalListData<T>({
    required FutureResult<JsonMap> Function() apiCall,
    required T? Function(JsonMap) fromJson,
    List<T>? previousData,
  }) async {
    final previous = previousData == null
        ? null
        : List<T>.unmodifiable(previousData);
    final response = await apiCall();
    return response.fold(
      (failure) =>
          NormalFailureState<List<T>>(failure: failure, data: previous),
      (json) {
        try {
          final items = successDataOnList(data: json, fromJson: fromJson);
          if (items != null) return NormalSuccessState<List<T>>(data: items);
        } catch (error) {
          AppLogger.error('API list decoding failed', error: error);
        }
        return NormalFailureState<List<T>>(
          failure: const Failure(FailureCode.invalidResponse),
          data: previous,
        );
      },
    );
  }

  static Future<PaginationState<T>> fetchPaginatedData<T>({
    required FutureResult<JsonMap> Function() apiCall,
    required T? Function(JsonMap) fromJson,
    required PaginationState<T> currentState,
  }) async {
    PaginationFailureState<T> failed(Failure failure) =>
        PaginationFailureState<T>(
          failure: failure,
          data: currentState.data,
          currentPage: currentState.currentPage,
          lastPage: currentState.lastPage,
          totalRecord: currentState.totalRecord,
          first: currentState.first,
          last: currentState.last,
          pageSize: currentState.pageSize,
        );
    final response = await apiCall();
    return response.fold(failed, (json) {
      try {
        final body = successDataOnMap(data: json, fromJson: (body) => body);
        if (body != null) {
          final page = PaginationModel.fromJson<T>(body, fromJson);
          if (page != null) {
            return PaginationSuccessState<T>(
              data: [...?currentState.data, ...page.data],
              currentPage: page.page.pageNumber + 1,
              lastPage: page.page.totalPage,
              totalRecord: page.page.totalElement,
              first: page.page.first,
              last: page.page.last,
              pageSize: page.page.pageSize,
            );
          }
        }
      } catch (error) {
        AppLogger.error('Paginated API response decoding failed', error: error);
      }
      return failed(const Failure(FailureCode.invalidResponse));
    });
  }
}
