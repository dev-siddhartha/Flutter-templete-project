import 'package:flutter/material.dart';
import 'package:flutter_template/app/app.dart';
import 'package:flutter_template/app/di/injectable.dart';
import 'package:flutter_template/app/router/route_config.dart';
import 'package:flutter_template/core/cubits/language_cubit/language_cubit.dart';
import 'package:flutter_template/core/cubits/theme_cubit/theme_cubit.dart';
import 'package:flutter_template/core/images/public_image_repository.dart';
import 'package:flutter_template/core/services/device_integrity/device_integrity_state.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_result.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/session/sign_in_session_impl.dart';
import 'package:flutter_template/core/utils/navigation_service.dart';
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service.dart';
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_service.dart';
import 'package:flutter_template/features/auth/auth.dart';
import 'package:flutter_template/features/auth/domain/auth_repository.dart';
import 'package:flutter_template/features/dashboard/dashboard.dart';
import 'package:flutter_template/features/profile/domain/profile.dart';
import 'package:flutter_template/features/profile/domain/profile_repository.dart';
import 'package:flutter_template/features/profile/profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' show Right;
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _Storage extends Mock implements SecureStorageService {}

class _Preferences extends Mock implements SharedPrefsService {}

class _Images extends Mock implements PublicImageRepository {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockAuthSession extends Mock implements AuthSessionService {}

class _ProfileRepository extends Mock implements ProfileRepository {}

/// The real app, router and session with fake storage and repositories.
///
/// Create it inside each test so its futures run on the test's fake clock, and
/// call `getIt.reset` in `tearDown`.
class TestApp {
  TestApp() {
    final profiles = _ProfileRepository();
    when(
      () => storage.writeSecureData(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => storage.deleteSecureData(key: any(named: 'key')),
    ).thenAnswer((_) async {});
    when(
      () => preferences.removeKey(key: any(named: 'key')),
    ).thenAnswer((_) async {});
    when(profiles.getProfile).thenAnswer(
      (_) async => const Right(
        Profile(
          id: 1,
          firstName: 'Example',
          lastName: 'User',
          email: 'user@example.com',
        ),
      ),
    );
    session = SessionStore(storage, preferences);
    getIt
      ..registerSingleton(NavigationService())
      ..registerSingleton(ThemeCubit(preferences))
      ..registerSingleton(LanguageCubit(preferences))
      ..registerSingleton(LoginBloc(auth, SignInSessionImpl(session, device)))
      ..registerSingleton(AuthCubit(authSession))
      ..registerSingleton(ProfileBloc(profiles, session))
      ..registerSingleton(BottomNavCubit(session));
    router = buildRouter(session, device);
  }

  final SecureStorageService storage = _Storage();
  final SharedPrefsService preferences = _Preferences();
  final auth = MockAuthRepository();
  final authSession = MockAuthSession();
  final device = DeviceIntegrityState()..update(const DeviceSecurityResult());
  late final SessionStore session;
  late final GoRouter router;

  Future<void> signIn() => session.save(
    SessionTokens(
      accessToken: 'example-access',
      refreshToken: 'example-refresh',
      expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 10)),
    ),
    session.generation,
  );

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MyApp(router: router, images: _Images()));
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    session.dispose();
  }
}
