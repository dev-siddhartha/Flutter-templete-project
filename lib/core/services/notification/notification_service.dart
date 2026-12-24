import 'dart:convert';
import 'dart:ui';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_template/core/services/notification/notification_navigation_service.dart';
import 'package:injectable/injectable.dart';

@pragma('vm:entry-point')
void localNotificationResponseHandler(NotificationResponse response) {
  NotificationNavigationService.handlePayload(response.payload);
}

@pragma('vm:entry-point')
void localBackgroundMessagingHandler(NotificationResponse response) {
  // Actions remain inert until a foreground app can validate the target.
}

@pragma('vm:entry-point')
Future<void> firebaseBackgroundMessagingHandler(RemoteMessage message) async {
  // Silent messages never perform actions. FCM displays standard notification
  // payloads itself; data-only display messages need a local notification.
  if (NotificationNavigationService.isSilent(message.data) ||
      message.notification != null) {
    return;
  }
  final title = message.data['title'];
  final body = message.data['body'];
  if ((title is! String || title.isEmpty) &&
      (body is! String || body.isEmpty)) {
    return;
  }

  DartPluginRegistrant.ensureInitialized();
  final plugin = FlutterLocalNotificationsPlugin();
  const settings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    iOS: DarwinInitializationSettings(),
  );
  await plugin.initialize(settings: settings);
  await plugin.show(
    id: message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
    title: title is String ? title : null,
    body: body is String ? body : null,
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        'general_notification',
        'General notifications',
        channelDescription: 'App notifications',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentBanner: true,
        presentSound: true,
      ),
    ),
    payload: jsonEncode(message.data),
  );
}

@lazySingleton
class NotificationService {
  NotificationService()
    : flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  @visibleForTesting
  NotificationService.withPlugin(this.flutterLocalNotificationsPlugin);

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin;
  bool _initialized = false;

  Future<void> initializeLocalNotification() async {
    if (_initialized) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
      macOS: DarwinInitializationSettings(),
      linux: LinuxInitializationSettings(
        defaultActionName: 'Open notification',
      ),
    );
    await flutterLocalNotificationsPlugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: localNotificationResponseHandler,
      onDidReceiveBackgroundNotificationResponse:
          localBackgroundMessagingHandler,
    );
    _initialized = true;

    FirebaseMessaging.onMessage.listen((message) {
      if (NotificationNavigationService.isSilent(message.data)) return;
      showNotification(message);
    });
    FirebaseMessaging.onMessageOpenedApp.listen(
      NotificationNavigationService.handleMessage,
    );

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      NotificationNavigationService.handleMessage(initialMessage);
    }

    final launchDetails = await flutterLocalNotificationsPlugin
        .getNotificationAppLaunchDetails();
    final payload = launchDetails?.notificationResponse?.payload;
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      NotificationNavigationService.handlePayload(payload);
    }
  }

  Future<bool?> requestPermission() async =>
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);

  Future<void> showNotification(RemoteMessage message) async {
    final title =
        message.notification?.title ?? message.data['title'] as String?;
    final body = message.notification?.body ?? message.data['body'] as String?;
    if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) {
      return;
    }
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'general_notification',
        'General notifications',
        channelDescription: 'App notifications',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentBanner: true,
        presentSound: true,
      ),
    );
    await flutterLocalNotificationsPlugin.show(
      id: message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
      notificationDetails: details,
      payload: jsonEncode(message.data),
    );
  }
}
