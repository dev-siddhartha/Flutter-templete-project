import 'package:flutter_template/app/di/injectable.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/routes/route_names.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';
import 'package:flutter_template/features/auth/auth.dart';
import 'package:flutter_template/features/dashboard/dashboard.dart';
import 'package:flutter_template/features/profile/domain/profile.dart';
import 'package:flutter_template/features/profile/profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../support/test_app.dart';

void main() {
  tearDown(getIt.reset);

  testWidgets('sign-out clears session objects and the navigation stack', (
    tester,
  ) async {
    final app = TestApp();
    await app.signIn();
    await app.pump(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);

    getIt<BottomNavCubit>().updateScreen(BottomNavString.profile);
    app.router.pushNamed(RouteNames.profileScreenRoute).ignore();
    await tester.pumpAndSettle();
    expect(app.router.canPop(), isTrue);
    expect(getIt<ProfileBloc>().state.detailState.data, isNotNull);

    await app.session.clear();
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(ProfileScreen, skipOffstage: false), findsNothing);
    expect(app.router.canPop(), isFalse);

    // Add every new session-lifetime object here (STATE-8).
    expect(
      getIt<ProfileBloc>().state.detailState,
      isA<NormalInitialState<Profile>>(),
    );
    expect(getIt<BottomNavCubit>().state, [BottomNavString.home]);
    expect(app.session.tokens, isNull);
    await app.close(tester);
  });

  testWidgets('sign-in failures never show server text', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    for (final (code, text) in [
      (FailureCode.unauthorized, 'Unable to sign in with these credentials'),
      (FailureCode.offline, 'You are offline'),
      (FailureCode.unknown, 'Something went wrong. Please try again.'),
      (FailureCode.server, 'Something went wrong. Please try again.'),
    ]) {
      when(
        () => app.auth.loginUser(username: 'user', password: 'sample'),
      ).thenAnswer(
        (_) async => Left(Failure(code, message: 'SQL error at users.dart')),
      );
      getIt<LoginBloc>().add(
        const LoginUserEvent(username: 'user', password: 'sample'),
      );
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
      expect(find.textContaining('SQL'), findsNothing);
    }
    await app.close(tester);
  });
}
