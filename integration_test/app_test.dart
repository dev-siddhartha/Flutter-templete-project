// Example integration test - see docs/testing.md "Integration tests" for the pattern
// this follows. Needs a connected device/emulator plus config_dev.json and the dev
// Firebase config files in place (see config_dev.json.example and platform examples).
//
// Run with: flutter test integration_test/app_test.dart --flavor dev
//   --dart-define-from-file=config_dev.json -d <device-id>
import 'package:flutter_template/app/entry_point.dart';
import 'package:flutter_template/features/auth/presentation/screens/login_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app boots to the login screen when logged out', (tester) async {
    // Runs the same bootstrap as lib/main_dev.dart (DI, Hive, network,
    // Firebase) - integration tests run on a real device/emulator, so
    // real platform channels are available, unlike plain `flutter test`.
    await EntryPoint().initializeApp(envType: EnvType.dev);
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
