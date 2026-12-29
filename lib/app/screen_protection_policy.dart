import 'dart:async';

import 'package:flutter_template/core/routes/route_names.dart';
import 'package:flutter_template/core/services/screen_protection/screen_protection.dart';
import 'package:flutter_template/core/utils/navigation_service.dart';
import 'package:flutter_template/features/dashboard/dashboard.dart';
import 'package:injectable/injectable.dart';

/// Every screen is protected unless it is listed here, so a new screen can't be
/// left out by mistake. Unnamed routes, such as dialogs, are protected too.
@lazySingleton
class ScreenProtectionPolicy {
  ScreenProtectionPolicy(this._navigation, this._tabs, this._protection);

  final NavigationService _navigation;
  final BottomNavCubit _tabs;
  final ScreenProtection _protection;
  StreamSubscription<List<String>>? _tabChanges;

  static const _openRoutes = {
    RouteNames.initialRoute,
    RouteNames.loginRoute,
    RouteNames.homeScreenRoute,
    RouteNames.deviceWarningRoute,
    RouteNames.deviceBlockedRoute,
  };

  /// Dashboard tabs are not routes, so they are listed separately.
  static const _openTabs = {BottomNavString.home};

  void start() {
    if (_tabChanges != null) return;
    _navigation.addListener(_update);
    _tabChanges = _tabs.stream.listen((_) => _update());
    _update();
  }

  void _update() {
    final routes = _navigation.routes;
    if (routes.isEmpty) return;
    unawaited(
      _protection.setEnabled(
        routes.last == RouteNames.dashboardRoute
            ? !_openTabs.contains(_tabs.state.last)
            : !_openRoutes.contains(routes.last),
      ),
    );
  }

  @disposeMethod
  Future<void> dispose() async {
    _navigation.removeListener(_update);
    await _tabChanges?.cancel();
  }
}
