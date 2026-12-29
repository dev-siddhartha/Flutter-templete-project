import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_template/app/di/injectable.dart';
import 'package:flutter_template/app/entry_point.dart';
import 'package:flutter_template/app/notification_permission_prompt.dart';
import 'package:flutter_template/app/screen_protection_policy.dart';
import 'package:flutter_template/core/constants/environment_config.dart';
import 'package:flutter_template/core/images/public_image_repository.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/device_integrity/device_integrity_service.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_result.dart';
import 'package:flutter_template/core/services/firebase/firebase_service.dart';
import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/storage/cache/hive/hive_initializer.dart';
import 'package:flutter_template/core/utils/secure_storage/keep_items_on_device.dart';
import 'package:flutter_template/core/utils/secure_storage/reinstall_cleanup.dart';
import 'package:flutter_template/features/auth/auth.dart';
import 'package:flutter_template/features/auth/data/auth_session_service_impl.dart';
import 'package:flutter_template/features/dashboard/dashboard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' show Left;
import 'package:mocktail/mocktail.dart';

import '../support/test_app.dart';

class _Integrity extends Mock implements DeviceIntegrityService {}

class _Cleanup extends Mock implements ReinstallCleanup {}

class _KeepItems extends Mock implements KeepItemsOnDevice {}

class _Hive extends Mock implements HiveInitializer {}

class _Network extends Mock implements NetworkService {}

class _Policy extends Mock implements ScreenProtectionPolicy {}

class _Images extends Mock implements PublicImageRepository {}

class _Firebase extends Mock implements AbsFirebaseService {}

void main() {
  tearDown(getIt.reset);

  /// Starts the real entry point with a stored session or without one.
  Future<void> start(
    WidgetTester tester, {
    required _Firebase firebase,
    Failure? refreshFailure,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = TestApp();
    final integrity = _Integrity();
    final cleanup = _Cleanup();
    final hive = _Hive();
    final network = _Network();
    final session = AuthSessionServiceImpl(app.auth, app.session);
    when(
      integrity.checkAtLaunch,
    ).thenAnswer((_) async => const DeviceSecurityResult());
    when(integrity.reportLaunch).thenAnswer((_) async {});
    when(cleanup.run).thenAnswer((_) async {});
    when(hive.init).thenAnswer((_) async {});
    when(
      () => network.initializeNetworkService(sessionHandler: session),
    ).thenAnswer((_) async {});
    when(firebase.requestNotificationPermission).thenAnswer((_) async {});
    when(() => app.storage.readSecureData(key: any(named: 'key'))).thenAnswer(
      (_) async => refreshFailure == null
          ? null
          : jsonEncode(
              SessionTokens(
                accessToken: 'stored-access',
                refreshToken: 'stored-refresh',
                expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
              ).toStorage(),
            ),
    );
    if (refreshFailure != null) {
      when(
        () => app.auth.refreshSession(refreshToken: 'stored-refresh'),
      ).thenAnswer((_) async => Left(refreshFailure));
    }
    final onError = FlutterError.onError;
    final onPlatformError = PlatformDispatcher.instance.onError;
    final errorWidget = ErrorWidget.builder;
    try {
      unawaited(
        EntryPoint(
          configure: () async {
            getIt
              ..registerSingleton(
                EnvironmentConfig.forTesting(
                  appEnvironment: 'dev',
                  baseUrl: 'https://example.com',
                ),
              )
              ..registerSingleton<DeviceIntegrityService>(integrity)
              ..registerSingleton(app.device)
              ..registerSingleton<ReinstallCleanup>(cleanup)
              ..registerSingleton<KeepItemsOnDevice>(_KeepItems())
              ..registerSingleton<HiveInitializer>(hive)
              ..registerSingleton<NetworkService>(network)
              ..registerSingleton<AuthSessionService>(session)
              ..registerSingleton(app.session)
              ..registerSingleton<AbsFirebaseService>(firebase)
              ..registerSingleton<ScreenProtectionPolicy>(_Policy())
              ..registerSingleton<PublicImageRepository>(_Images())
              ..registerSingleton(
                NotificationPermissionPrompt(app.session, firebase),
              );
          },
        ).initializeApp(envType: EnvType.dev),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    } finally {
      FlutterError.onError = onError;
      PlatformDispatcher.instance.onError = onPlatformError;
      ErrorWidget.builder = errorWidget;
    }
    addTearDown(app.session.dispose);
  }

  _Firebase workingFirebase() {
    final firebase = _Firebase();
    when(firebase.initializeFirebaseCrashlytics).thenAnswer((_) async {});
    when(firebase.initializeFirebaseNotification).thenAnswer((_) async {});
    return firebase;
  }

  testWidgets('a signed-in user can open the app while offline', (
    tester,
  ) async {
    await start(
      tester,
      firebase: workingFirebase(),
      refreshFailure: const Failure(FailureCode.offline),
    );
    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('a refused session opens the sign-in screen', (tester) async {
    await start(
      tester,
      firebase: workingFirebase(),
      refreshFailure: const Failure(FailureCode.unauthorized, statusCode: 401),
    );
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('a broken or hanging Firebase does not stop the app', (
    tester,
  ) async {
    final firebase = _Firebase();
    when(
      firebase.initializeFirebaseCrashlytics,
    ).thenAnswer((_) => Completer<void>().future);
    when(
      firebase.initializeFirebaseNotification,
    ).thenThrow(StateError('Firebase is unavailable'));
    await start(tester, firebase: firebase);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('notification permission is asked only after sign-in', (
    tester,
  ) async {
    final signedOut = workingFirebase();
    await start(tester, firebase: signedOut);
    verifyNever(signedOut.requestNotificationPermission);
  });

  testWidgets('a signed-in user is asked once the app is open', (tester) async {
    final signedIn = workingFirebase();
    await start(
      tester,
      firebase: signedIn,
      refreshFailure: const Failure(FailureCode.offline),
    );
    verify(signedIn.requestNotificationPermission).called(1);
  });
}
