import 'package:flutter/foundation.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';

@immutable
sealed class PaginationState<T> extends NormalState<List<T>> {
  final int currentPage;
  final int lastPage;
  final int totalRecord;
  final bool first;
  final bool last;
  final int pageSize;

  const PaginationState({
    super.data,
    super.failure,
    required this.currentPage,
    required this.lastPage,
    required this.totalRecord,
    required this.first,
    required this.last,
    required this.pageSize,
  });

  @override
  List<Object?> get props =>
      super.props + [currentPage, lastPage, totalRecord, first, last, pageSize];
}

class PaginationInitialState<T> extends PaginationState<T> {
  const PaginationInitialState()
    : super(
        data: const [],
        currentPage: 1,
        lastPage: 1,
        totalRecord: 0,
        first: true,
        last: true,
        pageSize: 0,
      );
}

class PaginationLoadingState<T> extends PaginationState<T> {
  PaginationLoadingState({List<T>? data, super.currentPage = 1})
    : super(
        data: data == null ? null : List.unmodifiable(data),
        lastPage: 1,
        totalRecord: 0,
        first: true,
        last: true,
        pageSize: 0,
      );
}

class PaginationSuccessState<T> extends PaginationState<T> {
  PaginationSuccessState({
    required List<T> data,
    super.currentPage = 1,
    super.lastPage = 1,
    super.totalRecord = 0,
    super.first = true,
    super.last = true,
    super.pageSize = 0,
  }) : super(data: List.unmodifiable(data));
}

class PaginationFailureState<T> extends PaginationState<T> {
  PaginationFailureState({
    required Failure failure,
    List<T>? data,
    super.currentPage = 1,
    super.lastPage = 1,
    super.totalRecord = 0,
    super.first = true,
    super.last = true,
    super.pageSize = 0,
  }) : super(
         failure: failure,
         data: data == null ? null : List.unmodifiable(data),
       );
}
