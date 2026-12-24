import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_template/core/routes/route_names.dart';
import 'package:go_router/go_router.dart';

/// Routes notification taps through the same GoRouter redirect guard as links.
/// Notification data is untrusted; only these known app routes are accepted.
class NotificationNavigationService {
  NotificationNavigationService._();

  static const routeKey = 'route';
  static const _allowedRoutes = {
    RouteNames.dashboardRoute,
    RouteNames.homeScreenRoute,
    RouteNames.historyScreenRoute,
    RouteNames.profileScreenRoute,
  };

  static GoRouter? _router;
  static String? _pendingRoute;

  static void attachRouter(GoRouter router) {
    _router = router;
    final route = _pendingRoute;
    if (route == null) return;
    _pendingRoute = null;
    SchedulerBinding.instance.addPostFrameCallback((_) => router.go(route));
  }

  static bool isSilent(Map<String, dynamic> data) =>
      data['notificationType'] == 'SILENT_PUSH';

  static void handleMessage(RemoteMessage message) {
    if (isSilent(message.data)) return;
    _openAllowedRoute(message.data[routeKey]);
  }

  static void handlePayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic> || isSilent(decoded)) return;
      _openAllowedRoute(decoded[routeKey]);
    } on FormatException {
      // Ignore malformed notification payloads.
    }
  }

  static void _openAllowedRoute(Object? candidate) {
    if (candidate is! String || !_allowedRoutes.contains(candidate)) return;
    final router = _router;
    if (router == null) {
      _pendingRoute = candidate;
    } else {
      router.go(candidate);
    }
  }
}
