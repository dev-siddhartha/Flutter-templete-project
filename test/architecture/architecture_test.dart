import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _package = 'flutter_template';
const _maxLines = 600;
const _sizeExceptions = <String>{};
const _domainPackages = {
  'collection',
  'equatable',
  'freezed_annotation',
  'fpdart',
  'injectable',
  'meta',
};

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

Iterable<File> _dartFiles(String root) => Directory(root)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .where((f) => !RegExp(r'\.(g|freezed|config)\.dart$').hasMatch(f.path));

String _path(File file) => file.path.replaceAll(r'\', '/');

String _target(String from, String uri) {
  const prefix = 'package:$_package/';
  if (uri.startsWith(prefix)) return 'lib/${uri.substring(prefix.length)}';
  if (uri.contains(':')) return uri;
  return Uri.parse(from).resolve(uri).path;
}

Map<String, Set<String>> _graph() => {
  for (final file in _dartFiles('lib'))
    _path(file): {
      for (final match in _directive.allMatches(file.readAsStringSync()))
        _target(_path(file), match[1]!),
    },
};

String? _feature(String path) =>
    RegExp('^lib/features/([^/]+)/').firstMatch(path)?.group(1);

void main() {
  final graph = _graph();

  List<String> violations(bool Function(String from, String to) forbidden) => [
    for (final MapEntry(key: from, value: targets) in graph.entries)
      for (final to in targets)
        if (forbidden(from, to)) '$from -> $to',
  ];

  test('core imports no feature and no app code', () {
    expect(
      violations(
        (from, to) =>
            from.startsWith('lib/core/') &&
            (to.startsWith('lib/features/') || to.startsWith('lib/app/')),
      ),
      isEmpty,
    );
  });

  test('features never import app code', () {
    expect(
      violations(
        (from, to) => _feature(from) != null && to.startsWith('lib/app/'),
      ),
      isEmpty,
    );
  });

  test('features use only the public file of another feature', () {
    expect(
      violations((from, to) {
        final source = _feature(from);
        final target = _feature(to);
        return source != null &&
            target != null &&
            source != target &&
            to != 'lib/features/$target/$target.dart';
      }),
      isEmpty,
    );
  });

  test('domain is plain Dart and knows no other layer', () {
    expect(
      violations((from, to) {
        if (!from.contains('/domain/')) return false;
        if (to.startsWith('dart:')) return to == 'dart:ui' || to == 'dart:io';
        if (to.startsWith('package:')) {
          return !_domainPackages.contains(to.substring(8).split('/').first);
        }
        return to.contains('/data/') || to.contains('/presentation/');
      }),
      isEmpty,
    );
  });

  test('presentation never imports data', () {
    expect(
      violations(
        (from, to) => from.contains('/presentation/') && to.contains('/data/'),
      ),
      isEmpty,
    );
  });

  test('data never imports presentation', () {
    expect(
      violations(
        (from, to) => from.contains('/data/') && to.contains('/presentation/'),
      ),
      isEmpty,
    );
  });

  test(
    'presentation uses repositories without transport or storage imports',
    () {
      const forbidden = [
        'package:dio/',
        'package:flutter_secure_storage/',
        'package:shared_preferences/',
        'package:hive/',
        'package:http/',
        'lib/core/services/network_service/',
        'lib/core/storage/',
        'lib/core/utils/secure_storage/',
        'lib/core/utils/shared_preferences/',
      ];
      expect(
        violations(
          (from, to) =>
              from.contains('/presentation/') && forbidden.any(to.startsWith),
        ),
        isEmpty,
      );
    },
  );

  test(
    'features with data implement all three layers and expose their public file',
    () {
      final paths = graph.keys;
      final features = paths.map(_feature).nonNulls.toSet();
      for (final feature in features) {
        final base = 'lib/features/$feature/';
        expect(paths, contains('$base$feature.dart'));
        if (paths.any((path) => path.startsWith('${base}data/'))) {
          expect(
            paths.any((path) => path.startsWith('${base}domain/')),
            isTrue,
          );
          expect(
            paths.any((path) => path.startsWith('${base}presentation/')),
            isTrue,
          );
        }
      }
    },
  );

  test('service location only occurs in app composition', () {
    final invalid = [
      for (final file in _dartFiles('lib'))
        if (!_path(file).startsWith('lib/app/') &&
            RegExp(r'\bgetIt\s*<').hasMatch(file.readAsStringSync()))
          _path(file),
    ];
    expect(invalid, isEmpty);
  });
  test('raw API JSON never leaves the data layer', () {
    final invalid = [
      for (final file in _dartFiles('lib/features'))
        if (!_path(file).contains('/data/') &&
            RegExp(
              r'\bJsonMap\b|Map<String, (?:dynamic|Object\?)>',
            ).hasMatch(file.readAsStringSync()))
          _path(file),
    ];
    expect(invalid, isEmpty);
  });
  test('features have no import cycle of any length', () {
    final uses = <String, Set<String>>{};
    for (final MapEntry(key: from, value: targets) in graph.entries) {
      final source = _feature(from);
      if (source == null) continue;
      for (final target in targets.map(_feature).nonNulls) {
        if (target != source) (uses[source] ??= {}).add(target);
      }
    }

    final done = <String>{};
    List<String>? findCycle(String node, List<String> path) {
      if (path.contains(node)) return [...path, node];
      if (done.contains(node)) return null;
      for (final next in uses[node] ?? const <String>{}) {
        final cycle = findCycle(next, [...path, node]);
        if (cycle != null) return cycle;
      }
      done.add(node);
      return null;
    }

    for (final feature in uses.keys) {
      expect(findCycle(feature, const []), isNull);
    }
  });

  test('files stay within the size limit', () {
    final tooLong = [
      for (final file in _dartFiles('lib'))
        if (!_sizeExceptions.contains(_path(file)) &&
            file.readAsLinesSync().length > _maxLines)
          _path(file),
    ];
    expect(tooLong, isEmpty);
  });
}
