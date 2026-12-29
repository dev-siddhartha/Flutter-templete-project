import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_template/app/di/injectable.dart';
import 'package:flutter_template/app/entry_point.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('a failed start shows an error with a working retry', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final onError = FlutterError.onError;
    final onPlatformError = PlatformDispatcher.instance.onError;
    final errorWidget = ErrorWidget.builder;
    addTearDown(getIt.reset);
    try {
      // Tests set no Dart defines, so the settings check refuses to start.
      await tester.runAsync(
        () => EntryPoint().initializeApp(envType: EnvType.dev),
      );
      await tester.pump();
      expect(find.text('Unable to start the app'), findsOneWidget);

      ErrorWidget.builder = errorWidget;
      await tester.runAsync(() async {
        await tester.tap(find.text('Retry'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      final restarted = ErrorWidget.builder != errorWidget;
      await tester.pump();
      expect(restarted, isTrue);
      expect(find.text('Unable to start the app'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    } finally {
      FlutterError.onError = onError;
      PlatformDispatcher.instance.onError = onPlatformError;
      ErrorWidget.builder = errorWidget;
    }
  });
}
