import 'package:flutter_template/core/type_defs.dart';

T? successDataOnMap<T>({
  required JsonMap data,
  required T? Function(JsonMap) fromJson,
}) {
  final response = data.containsKey('data') ? data['data'] : data;
  if (response is! JsonMap) return null;
  final nested = response['data'];
  return fromJson(nested is JsonMap ? nested : response);
}

List<T>? successDataOnList<T>({
  required JsonMap data,
  required T? Function(JsonMap) fromJson,
}) {
  final response = data['data'];
  final Object? list = response is JsonMap ? response['data'] : response;
  if (list is! List<Object?>) return null;

  final items = <T>[];
  for (final item in list) {
    if (item is! JsonMap) return null;
    final parsed = fromJson(item);
    if (parsed == null) return null;
    items.add(parsed);
  }
  return List.unmodifiable(items);
}
