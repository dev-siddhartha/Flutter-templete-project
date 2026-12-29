import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_template/core/services/firebase/crash_reporter.dart';
import 'package:flutter_template/core/services/firebase/firebase_service.dart';
import 'package:flutter_template/core/services/notification/notification_service.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: AbsFirebaseService)
class FirebaseServiceImpl implements AbsFirebaseService {
  FirebaseServiceImpl(this._notificationService);

  final NotificationService _notificationService;

  @override
  Future<void> initializeFirebaseCrashlytics() => CrashReporter.start();

  @override
  Future<void> initializeFirebaseNotification() async {
    await CrashReporter.start();
    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundMessagingHandler);
    await _notificationService.initializeLocalNotification();
  }

  @override
  Future<void> requestNotificationPermission() async {
    await CrashReporter.start();
    final settings = await FirebaseMessaging.instance.requestPermission();
    if (settings.authorizationStatus != AuthorizationStatus.authorized &&
        settings.authorizationStatus != AuthorizationStatus.provisional) {
      AppLogger.info('Notification permission unavailable');
    }
  }

  @override
  Future<String> getFcmToken() async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null) throw StateError('Push token unavailable');
    return token;
  }
}
