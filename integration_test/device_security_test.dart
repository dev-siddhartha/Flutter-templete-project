// Runs the real native checks. It contacts no server, but iOS needs the dev
// Firebase file to start.
//
//   flutter test integration_test/device_security_test.dart --flavor dev -d <id>
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter/services.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const checks = PluginDeviceSecurityChecks();

  testWidgets('every check answers on this device', (tester) async {
    final issues = await checks.deviceIssues();
    // Shown in the test output: compare it with what this device really is.
    debugPrint('Device issues: ${issues.map((i) => i.name).join(', ')}');

    if (defaultTargetPlatform == TargetPlatform.android) {
      expect(await checks.native<bool>('checkFridaPort'), isFalse);
      expect(await checks.native<bool>('checkProcMaps'), isFalse);
      expect(await checks.native<bool>('checkTracerPid'), isFalse);
      expect(
        await checks.native<String>('getSignatureHash'),
        matches(RegExp(r'^[0-9a-f]{64}$')),
      );
    } else {
      expect(await checks.native<bool>('checkFridaPort'), isFalse);
      expect(await checks.native<bool>('checkInjectedLibraries'), isFalse);
      expect(await checks.isBundleTampered('com.example.other'), isTrue);
    }
  });

  testWidgets('a protected screen still draws and takes touches', (
    tester,
  ) async {
    const channel = MethodChannel('app/screen_security');
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: FilledButton(
            onPressed: () => taps++,
            child: const Text('Press'),
          ),
        ),
      ),
    );
    for (final protect in [true, false, true, false]) {
      await channel.invokeMethod<void>('setProtected', protect);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Press'));
    }
    expect(taps, 4);
  });
}
