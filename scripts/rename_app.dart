// Renames a fresh clone of this template. Run it once, before other changes:
//
//   dart run scripts/rename_app.dart <dart_package> <app.id> "<App Name>"
//   dart run scripts/rename_app.dart acme_wallet com.acme.wallet "Acme Wallet"
import 'dart:convert';
import 'dart:io';

const _oldPackage = 'flutter_template';
const _oldId = 'com.siddhartha.templete';
const _self = 'scripts/rename_app.dart';
const _reserved = {
  'abstract', 'as', 'assert', 'boolean', 'break', 'byte', 'case', 'catch', //
  'char', 'class', 'const', 'continue', 'default', 'do', 'double', 'else',
  'enum', 'extends', 'false', 'final', 'finally', 'float', 'for', 'fun',
  'goto', 'if', 'implements', 'import', 'in', 'instanceof', 'int',
  'interface', 'is', 'long', 'native', 'new', 'null', 'object', 'package',
  'private', 'protected', 'public', 'return', 'short', 'static', 'super',
  'switch', 'synchronized', 'this', 'throw', 'throws', 'transient', 'true',
  'try', 'typealias', 'typeof', 'val', 'var', 'void', 'volatile', 'when',
  'while',
};

Never _stop(String message) {
  stderr.writeln(message);
  exit(64);
}

Future<void> _run(String command, List<String> arguments) async {
  stdout.writeln('> $command ${arguments.join(' ')}');
  final process = await Process.start(
    command,
    arguments,
    mode: ProcessStartMode.inheritStdio,
    runInShell: Platform.isWindows,
  );
  if (await process.exitCode != 0) _stop('$command failed');
}

Future<void> main(List<String> arguments) async {
  if (arguments.length != 3) {
    _stop('Usage: dart run $_self <dart_package> <app.id> "<App Name>"');
  }
  final [package, id, name] = arguments;
  final segments = id.split('.');
  if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(package) ||
      _reserved.contains(package)) {
    _stop('Package: lowercase letters, digits and underscores.');
  }
  // Android refuses hyphens and iOS refuses underscores, so neither is allowed.
  if (segments.length < 2 ||
      !segments.every(RegExp(r'^[a-z][a-z0-9]*$').hasMatch) ||
      segments.any(_reserved.contains)) {
    _stop('App ID: two or more lowercase parts, such as com.acme.wallet.');
  }
  if (!RegExp(r'^[A-Za-z][A-Za-z0-9 -]*$').hasMatch(name)) {
    _stop('Name: letters, digits, spaces and hyphens.');
  }
  final gradle = File('android/app/build.gradle.kts');
  if (!gradle.existsSync() || !gradle.readAsStringSync().contains(_oldId)) {
    _stop('Run this from the root of a clone that has not been renamed yet.');
  }

  final listed = await Process.run('git', [
    'ls-files',
    '--cached',
    '--others',
    '--exclude-standard',
    '-z',
  ], stdoutEncoding: utf8);
  if (listed.exitCode != 0) _stop('git ls-files failed');

  var changed = 0;
  for (final path in (listed.stdout as String).split('\x00')) {
    // The documents describe the template itself.
    if (path.isEmpty || path == _self || path.endsWith('.md')) continue;
    final file = File(path);
    if (!file.existsSync()) continue;
    final String before;
    try {
      before = utf8.decode(file.readAsBytesSync());
    } on FormatException {
      continue; // An image or a font.
    }
    final after = before
        .replaceAll(_oldId, id)
        .replaceAll(_oldPackage, package)
        .replaceAll('Flutter Dev.app', '$name Dev.app')
        .replaceAll('"Flutter Dev"', '"$name Dev"')
        .replaceAll('Flutter UAT', '$name UAT')
        .replaceAll('Flutter Prod', name)
        .replaceAll('Flutter Template', name)
        .replaceAll(
          RegExp(r'DEVELOPMENT_TEAM = \w+;'),
          'DEVELOPMENT_TEAM = "";',
        );
    if (after == before) continue;
    file.writeAsStringSync(after);
    changed++;
  }

  for (final set in ['main', 'test']) {
    final root = 'android/app/src/$set/kotlin';
    final from = Directory('$root/${_oldId.replaceAll('.', '/')}');
    if (!from.existsSync()) continue;
    final to = '$root/${segments.join('/')}';
    for (final file in from.listSync(recursive: true).whereType<File>()) {
      final target = File('$to${file.path.substring(from.path.length)}');
      target.parent.createSync(recursive: true);
      file.renameSync(target.path);
    }
    // Removes the old folders, but only once they are empty.
    final folders = _oldId.split('.');
    for (final nested
        in from.listSync(recursive: true).whereType<Directory>().toList()
          ..sort((a, b) => b.path.length.compareTo(a.path.length))) {
      if (nested.listSync().isEmpty) nested.deleteSync();
    }
    for (var depth = folders.length; depth > 0; depth--) {
      final folder = Directory('$root/${folders.take(depth).join('/')}');
      if (folder.existsSync() && folder.listSync().isEmpty) folder.deleteSync();
    }
  }
  stdout.writeln('Updated $changed files.');

  await _run('flutter', ['pub', 'get']);
  await _run('flutter', ['gen-l10n']);
  await _run('dart', ['run', 'build_runner', 'build']);
  await _run('dart', ['format', 'lib', 'test', 'integration_test']);
  stdout.writeln('''

Done. Next:
- Translate app_title in lib/l10n/app_*.arb.
- Choose your Apple development team in Xcode.
- Replace the icons and the splash screen.
- Add Firebase files and config_<flavor>.json for the new app IDs.
- Set ios_expected_bundle_id and android_expected_build_signature. Builds
  block every user while the setting they need is missing.
- Set allow_emulator to true in config_dev.json to develop on an emulator.
- Delete $_self.''');
}
