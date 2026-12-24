import 'package:flutter_template/core/extensions/base_api_extension.dart';
import 'package:flutter_template/core/type_defs.dart';

class PaginationModel<T> {
  PaginationModel({required this.page, required Iterable<T> data})
    : data = List.unmodifiable(data);
  final Page page;
  final List<T> data;

  static PaginationModel<T>? fromJson<T>(
    JsonMap json,
    T? Function(JsonMap) fromJson,
  ) {
    final metadata = json['page'];
    if (metadata is! JsonMap) return null;
    final page = Page.fromJson(metadata);
    final data = successDataOnList(data: json, fromJson: fromJson);
    if (page == null || data == null) return null;
    return PaginationModel(page: page, data: data);
  }
}

class Page {
  const Page({
    required this.pageNumber,
    required this.totalPage,
    required this.totalElement,
    required this.first,
    required this.last,
    required this.pageSize,
  });
  final int pageNumber;
  final int totalPage;
  final int totalElement;
  final bool first;
  final bool last;
  final int pageSize;

  static Page? fromJson(JsonMap json) {
    if (json case {
      'pageNumber': final int page,
      'totalPage': final int pages,
      'totalElement': final int total,
      'first': final bool isFirst,
      'last': final bool isLast,
      'pageSize': final int size,
    } when page >= 0 && pages >= 0 && total >= 0 && size >= 0) {
      return Page(
        pageNumber: page,
        totalPage: pages,
        totalElement: total,
        first: isFirst,
        last: isLast,
        pageSize: size,
      );
    }
    return null;
  }
}
