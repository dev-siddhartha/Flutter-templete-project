import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_template/app/device_blocked_app.dart';
import 'package:flutter_template/app/di/injectable.dart';
import 'package:flutter_template/app/screen_protection_policy.dart';
import 'package:flutter_template/core/routes/route_names.dart';
import 'package:flutter_template/core/services/device_integrity/device_integrity_state.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_result.dart';
import 'package:flutter_template/core/services/screen_protection/screen_protection.dart';
import 'package:flutter_template/core/utils/navigation_service.dart';
import 'package:flutter_template/features/auth/auth.dart';
import 'package:flutter_template/features/dashboard/dashboard.dart';
import 'package:flutter_template/features/device_security/device_security.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' show Right, unit;
import 'package:mocktail/mocktail.dart';

import '../support/test_app.dart';

const _rooted = DeviceSecurityResult(risks: {DeviceRisk.rooted});
const _tampered = DeviceSecurityResult(risks: {DeviceRisk.tamperedApp});

void main() {
  tearDown(getIt.reset);

  testWidgets('a signed-out user is warned, may pass, but can not sign in', (
    tester,
  ) async {
    final app = TestApp()..device.update(_rooted);
    await app.pump(tester);
    expect(find.byType(DeviceWarningScreen), findsOneWidget);
    expect(find.textContaining('rooted'), findsOneWidget);

    // No other route opens before the warning is accepted.
    app.router.go(RouteNames.loginRoute);
    await tester.pumpAndSettle();
    expect(find.byType(DeviceWarningScreen), findsOneWidget);

    await tester.tap(find.text('Continue without signing in'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    getIt<LoginBloc>().add(
      const LoginUserEvent(username: 'user', password: 'sample'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("You can't sign in"), findsOneWidget);
    verifyNever(
      () => app.auth.loginUser(
        username: any(named: 'username'),
        password: any(named: 'password'),
      ),
    );
    await app.close(tester);
  });

  testWidgets('a signed-in user is blocked and can only sign out', (
    tester,
  ) async {
    final app = TestApp();
    await app.signIn();
    await app.pump(tester);
    app.router.pushNamed(RouteNames.profileScreenRoute).ignore();
    await tester.pumpAndSettle();

    // Found on a later check, with another screen open.
    app.device.update(_rooted);
    await tester.pumpAndSettle();
    expect(find.byType(DeviceBlockedScreen), findsOneWidget);
    expect(find.byType(DashboardScreen, skipOffstage: false), findsNothing);
    expect(app.router.canPop(), isFalse);
    app.router.go(RouteNames.dashboardRoute);
    await tester.pumpAndSettle();
    expect(find.byType(DeviceBlockedScreen), findsOneWidget);

    when(app.authSession.logout).thenAnswer((_) async {
      await app.session.clear();
      return Right(unit);
    });
    await tester.tap(find.text('Sign out and continue'));
    await tester.pumpAndSettle();
    expect(find.byType(DeviceWarningScreen), findsOneWidget);
    await app.close(tester);
  });

  testWidgets('a changed app blocks everyone with no way on', (tester) async {
    final app = TestApp()..device.update(_tampered);
    await app.pump(tester);
    expect(find.byType(DeviceBlockedScreen), findsOneWidget);
    expect(find.text('Sign out and continue'), findsNothing);
    await app.signIn();
    await tester.pumpAndSettle();
    expect(find.byType(DeviceBlockedScreen), findsOneWidget);
    expect(find.text('Sign out and continue'), findsNothing);

    app.device.update(const DeviceSecurityResult());
    await tester.pumpAndSettle();
    expect(find.byType(DashboardScreen), findsOneWidget);
    await app.close(tester);

    await tester.pumpWidget(const DeviceBlockedApp(result: _tampered));
    await tester.pumpAndSettle();
    expect(find.text("This app can't be opened"), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('screens are protected unless they are listed as open', (
    tester,
  ) async {
    final calls = <Object?>[];
    const channel = MethodChannel('app/screen_security');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setProtected') calls.add(call.arguments);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final app = TestApp();
    final policy = ScreenProtectionPolicy(
      getIt<NavigationService>(),
      getIt<BottomNavCubit>(),
      ScreenProtection(),
    )..start();
    await app.signIn();
    await app.pump(tester);
    expect(calls, [false], reason: 'home');

    getIt<BottomNavCubit>().updateScreen(BottomNavString.profile);
    await tester.pumpAndSettle();
    expect(calls, [false, true], reason: 'profile tab');
    getIt<BottomNavCubit>().updateScreen(BottomNavString.home);
    await tester.pumpAndSettle();
    expect(calls.last, false);

    app.router.pushNamed(RouteNames.historyScreenRoute).ignore();
    await tester.pumpAndSettle();
    expect(calls.last, true, reason: 'a screen nobody listed');
    app.router.pop();
    await tester.pumpAndSettle();
    expect(calls.last, false);

    final context = tester.element(find.byType(DashboardScreen));
    showDialog<void>(
      context: context,
      builder: (_) => const SizedBox.shrink(),
    ).ignore();
    await tester.pumpAndSettle();
    expect(calls.last, true, reason: 'an unnamed dialog');
    Navigator.of(context, rootNavigator: true).pop();
    await tester.pumpAndSettle();
    policy.dispose().ignore();
    await app.close(tester);
  });

  test('a failed protection call is tried again', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('app/screen_security');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var calls = 0;
    messenger.setMockMethodCallHandler(channel, (_) async {
      if (++calls == 1) throw PlatformException(code: 'x');
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final protection = ScreenProtection();
    await protection.setEnabled(true);
    await protection.setEnabled(true);
    await protection.setEnabled(true);
    expect(calls, 2);
  });

  test('sign-in stays refused until a check has passed', () {
    expect(DeviceIntegrityState().signInAllowed, isFalse);
  });
}
