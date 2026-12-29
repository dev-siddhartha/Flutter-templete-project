import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_template/app/di/injectable.dart';
import 'package:flutter_template/app/global_bloc_provider.dart';
import 'package:flutter_template/core/cubits/language_cubit/language_cubit.dart';
import 'package:flutter_template/core/cubits/theme_cubit/theme_cubit.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/session/sign_in_session.dart';
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_service.dart';
import 'package:flutter_template/features/auth/domain/auth_repository.dart';
import 'package:flutter_template/features/auth/domain/auth_session_service.dart';
import 'package:flutter_template/features/auth/presentation/bloc/auth_cubit/auth_cubit.dart';
import 'package:flutter_template/features/auth/presentation/bloc/login_bloc/login_bloc.dart';
import 'package:flutter_template/features/dashboard/presentation/bloc/bottom_nav_cubit/bottom_nav_cubit.dart';
import 'package:flutter_template/features/profile/domain/profile_repository.dart';
import 'package:flutter_template/features/profile/presentation/bloc/profile_bloc/profile_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Preferences extends Mock implements SharedPrefsService {}

class _AuthRepository extends Mock implements AuthRepository {}

class _AuthSessionService extends Mock implements AuthSessionService {}

class _SignInSession extends Mock implements SignInSession {}

class _ProfileRepository extends Mock implements ProfileRepository {}

class _SessionStore extends Mock implements SessionStore {}

void main() {
  late _Preferences preferences;
  late _AuthRepository authRepo;
  late _AuthSessionService authSessionService;
  late ThemeCubit theme;
  late LanguageCubit language;
  late LoginBloc login;
  late AuthCubit auth;
  late ProfileBloc profile;
  late BottomNavCubit bottomNav;

  setUpAll(() => registerFallbackValue(() {}));
  setUp(() async {
    await getIt.reset();
    preferences = _Preferences();
    authRepo = _AuthRepository();
    authSessionService = _AuthSessionService();
    final signInSession = _SignInSession();
    final profileRepo = _ProfileRepository();
    final session = _SessionStore();
    when(() => session.isSignedIn).thenReturn(false);
    when(() => session.addListener(any())).thenAnswer((_) {});
    when(() => session.removeListener(any())).thenAnswer((_) {});

    theme = ThemeCubit(preferences);
    language = LanguageCubit(preferences);
    login = LoginBloc(authRepo, signInSession);
    auth = AuthCubit(authSessionService);
    profile = ProfileBloc(profileRepo, session);
    bottomNav = BottomNavCubit(session);
    getIt.registerSingleton<ThemeCubit>(theme);
    getIt.registerSingleton<LanguageCubit>(language);
    getIt.registerSingleton<LoginBloc>(login);
    getIt.registerSingleton<AuthCubit>(auth);
    getIt.registerSingleton<ProfileBloc>(profile);
    getIt.registerSingleton<BottomNavCubit>(bottomNav);
  });
  tearDown(() async {
    await login.close();
    await auth.close();
    await profile.close();
    await bottomNav.close();
    await theme.close();
    await language.close();
    await getIt.reset();
  });

  testWidgets('descendants receive the shared app-level instances', (
    tester,
  ) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: GlobalBlocProvider().providers,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              expect(context.read<ThemeCubit>(), same(theme));
              expect(context.read<LanguageCubit>(), same(language));
              expect(context.read<LoginBloc>(), same(login));
              expect(context.read<AuthCubit>(), same(auth));
              expect(context.read<ProfileBloc>(), same(profile));
              expect(context.read<BottomNavCubit>(), same(bottomNav));
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  });
}
