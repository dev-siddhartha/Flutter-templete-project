import 'package:flutter_template/core/model/pagination_model.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';
import 'package:flutter_template/core/services/state/pagination_state.dart';
import 'package:flutter_template/core/type_defs.dart';

class ApiService {
  static Future<NormalState<T>> fetchNormalData<T>({
    required FutureResult<T> Function() apiCall,
    T? previousData,
  }) async => (await apiCall()).fold(
    (failure) => NormalFailureState<T>(failure: failure, data: previousData),
    (value) => NormalSuccessState<T>(data: value),
  );

  /// Adds a page to the rows already loaded. Pass [refresh] when loading the
  /// first page again, so that it replaces them.
  static Future<PaginationState<T>> fetchPaginatedData<T>({
    required FutureResult<PaginationModel<T>> Function() apiCall,
    required PaginationState<T> currentState,
    bool refresh = false,
  }) async => (await apiCall()).fold(
    (failure) => PaginationFailureState<T>(
      failure: failure,
      data: currentState.data,
      currentPage: currentState.currentPage,
      lastPage: currentState.lastPage,
      totalRecord: currentState.totalRecord,
      first: currentState.first,
      last: currentState.last,
      pageSize: currentState.pageSize,
    ),
    (result) => PaginationSuccessState<T>(
      data: [if (!refresh) ...?currentState.data, ...result.data],
      currentPage: result.page.pageNumber + 1,
      lastPage: result.page.totalPage,
      totalRecord: result.page.totalElement,
      first: result.page.first,
      last: result.page.last,
      pageSize: result.page.pageSize,
    ),
  );
}
