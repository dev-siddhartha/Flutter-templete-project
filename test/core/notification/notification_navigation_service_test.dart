import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_template/core/routes/route_names.dart';
import 'package:flutter_template/core/services/notification/notification_navigation_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _Router extends Mock implements GoRouter {}

void main() {
  testWidgets('a tap before the router exists opens once it is attached', (
    tester,
  ) async {
    NotificationNavigationService.handleMessage(
      const RemoteMessage(data: {'route': RouteNames.profileScreenRoute}),
    );
    final router = _Router();
    NotificationNavigationService.attachRouter(router);
    await tester.pumpWidget(const SizedBox.shrink());
    verify(() => router.go(RouteNames.profileScreenRoute)).called(1);
  });

  group('with a router', () {
    late _Router router;
    setUp(() {
      router = _Router();
      NotificationNavigationService.attachRouter(router);
    });

    test('opens an allowed route from a push or a local notification', () {
      const data = {'route': RouteNames.historyScreenRoute};
      NotificationNavigationService.handleMessage(
        const RemoteMessage(data: data),
      );
      NotificationNavigationService.handlePayload(jsonEncode(data));
      verify(() => router.go(RouteNames.historyScreenRoute)).called(2);
    });

    test('refuses unknown, malformed and external targets', () {
      for (final target in <Object?>[
        null,
        7,
        '',
        '/admin',
        RouteNames.loginRoute,
        '${RouteNames.profileScreenRoute}?id=1',
        'https://attacker.example/',
      ]) {
        NotificationNavigationService.handleMessage(
          RemoteMessage(data: {'route': target}),
        );
        NotificationNavigationService.handlePayload(
          jsonEncode({'route': target}),
        );
      }
      for (final payload in [null, '', 'not json', '[]', '"text"']) {
        NotificationNavigationService.handlePayload(payload);
      }
      verifyNever(() => router.go(any()));
    });

    test('a silent push never navigates', () {
      const data = {
        'notificationType': 'SILENT_PUSH',
        'route': RouteNames.profileScreenRoute,
      };
      NotificationNavigationService.handleMessage(
        const RemoteMessage(data: data),
      );
      NotificationNavigationService.handlePayload(jsonEncode(data));
      verifyNever(() => router.go(any()));
    });
  });
}
