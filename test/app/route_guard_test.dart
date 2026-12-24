import 'package:flutter_template/app/router/route_config.dart';
import 'package:flutter_template/core/routes/route_names.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('unknown and protected routes require sign-in', () {
    for (final route in [
      null,
      '/future-route',
      RouteNames.dashboardRoute,
      RouteNames.profileScreenRoute,
    ]) {
      expect(routeGuard(false, route), RouteNames.loginRoute);
    }
  });
  test('login is public but a signed-in session goes to dashboard', () {
    expect(routeGuard(false, RouteNames.loginRoute), isNull);
    expect(routeGuard(true, RouteNames.loginRoute), RouteNames.dashboardRoute);
    expect(routeGuard(true, RouteNames.profileScreenRoute), isNull);
  });
}
