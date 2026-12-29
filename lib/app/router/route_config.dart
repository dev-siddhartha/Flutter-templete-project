import 'package:flutter/material.dart';
import 'package:flutter_template/app/di/injectable.dart';
import 'package:flutter_template/core/routes/route_names.dart';
import 'package:flutter_template/core/services/device_integrity/device_integrity_state.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/utils/localization/localization_service.dart';
import 'package:flutter_template/core/utils/navigation_service.dart';
import 'package:flutter_template/features/auth/auth.dart';
import 'package:flutter_template/features/dashboard/dashboard.dart';
import 'package:flutter_template/features/device_security/device_security.dart';
import 'package:flutter_template/features/history/history.dart';
import 'package:flutter_template/features/home/home.dart';
import 'package:flutter_template/features/profile/profile.dart';
import 'package:go_router/go_router.dart';

const publicRoutes = {RouteNames.loginRoute};

String? routeGuard(bool signedIn, String? route) {
  if (!signedIn) {
    return publicRoutes.contains(route) ? null : RouteNames.loginRoute;
  }
  if (route == RouteNames.loginRoute || route == RouteNames.initialRoute) {
    return RouteNames.dashboardRoute;
  }
  return null;
}

/// Runs before [routeGuard], so no other screen opens while one is required.
String? deviceGuard(DeviceIntegrityScreen required, String? route) {
  final target = switch (required) {
    DeviceIntegrityScreen.none => null,
    DeviceIntegrityScreen.warning => RouteNames.deviceWarningRoute,
    DeviceIntegrityScreen.blocked => RouteNames.deviceBlockedRoute,
  };
  if (target != null) return target;
  return route == RouteNames.deviceWarningRoute ||
          route == RouteNames.deviceBlockedRoute
      ? RouteNames.initialRoute
      : null;
}

GoRouter buildRouter(SessionStore session, DeviceIntegrityState device) =>
    GoRouter(
      navigatorKey: NavigationService.rootNavigatorKey,
      initialLocation: RouteNames.initialRoute,
      overridePlatformDefaultLocation: true,
      refreshListenable: Listenable.merge([session, device]),
      observers: [MyNavigatorObserver(getIt<NavigationService>())],
      redirect: (context, state) {
        final route = state.fullPath;
        final target = deviceGuard(
          device.screenFor(signedIn: session.isSignedIn),
          route,
        );
        if (target != null) return target == route ? null : target;
        return routeGuard(session.isSignedIn, route);
      },
      errorBuilder: (context, state) =>
          Scaffold(body: Center(child: Text(l10(context).not_found))),
      routes: [
        GoRoute(
          path: RouteNames.initialRoute,
          name: RouteNames.initialRoute,
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: RouteNames.loginRoute,
          name: RouteNames.loginRoute,
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: RouteNames.deviceWarningRoute,
          name: RouteNames.deviceWarningRoute,
          builder: (context, state) => DeviceWarningScreen(
            result: device.result,
            onContinue: device.acceptWarning,
          ),
        ),
        GoRoute(
          path: RouteNames.deviceBlockedRoute,
          name: RouteNames.deviceBlockedRoute,
          builder: (context, state) => DeviceBlockedScreen(
            result: device.result,
            onSignOut: getIt<AuthCubit>().logout,
          ),
        ),
        GoRoute(
          path: RouteNames.dashboardRoute,
          name: RouteNames.dashboardRoute,
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: RouteNames.homeScreenRoute,
          name: RouteNames.homeScreenRoute,
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: RouteNames.historyScreenRoute,
          name: RouteNames.historyScreenRoute,
          builder: (context, state) => const HistoryScreen(),
        ),
        GoRoute(
          path: RouteNames.profileScreenRoute,
          name: RouteNames.profileScreenRoute,
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    );
