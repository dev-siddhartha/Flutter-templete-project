import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

const _maxChangedPixels = 0.02;
const _maxChannelChange = 128;

// Hosts smooth glyph edges differently, so small, faint changes pass.
// A moved, missing or strongly recoloured element still fails.
class _HostTolerantComparator extends LocalFileComparator {
  _HostTolerantComparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final expected = Uint8List.fromList(await getGoldenBytes(golden));
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      expected,
    );
    if (result.passed ||
        (result.diffPercent <= _maxChangedPixels &&
            await _largestChange(imageBytes, expected) < _maxChannelChange)) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }

  Future<int> _largestChange(Uint8List first, Uint8List second) async {
    final a = await _pixels(first);
    final b = await _pixels(second);
    if (a.length != b.length) return 255;
    var largest = 0;
    for (var i = 0; i < a.length; i++) {
      final change = (a[i] - b[i]).abs();
      if (change > largest) largest = change;
    }
    return largest;
  }

  Future<Uint8List> _pixels(Uint8List png) async {
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData();
    image.dispose();
    codec.dispose();
    return data!.buffer.asUint8List();
  }
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final current = goldenFileComparator;
  if (current is LocalFileComparator) {
    goldenFileComparator = _HostTolerantComparator(
      current.basedir.resolve('config_test.dart'),
    );
  }
  await testMain();
}
