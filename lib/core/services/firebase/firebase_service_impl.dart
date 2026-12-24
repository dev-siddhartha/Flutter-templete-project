import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_template/core/services/firebase/firebase_service.dart';
import 'package:flutter_template/core/services/notification/notification_service.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: AbsFirebaseService)
class FirebaseServiceImpl implements AbsFirebaseService {
  FirebaseServiceImpl(this._notificationService);

  final NotificationService _notificationService;

  @override
  Future<void> initializeFirebase() async {
    await Firebase.initializeApp();
    await initializeFirebaseCrashlytics();
    await initializeFirebaseNotification();
  }

  @override
  Future<void> initializeFirebaseNotification() async {
    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundMessagingHandler);
    final settings = await FirebaseMessaging.instance.requestPermission();
    if (settings.authorizationStatus != AuthorizationStatus.authorized &&
        settings.authorizationStatus != AuthorizationStatus.provisional) {
      AppLogger.info('Notification permission unavailable');
    }
    await _notificationService.initializeLocalNotification();
  }

  @override
  Future<void> initializeFirebaseCrashlytics() async {
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
      kReleaseMode,
    );
    if (!kReleaseMode) return;
    FlutterError.onError = (details) {
      unawaited(
        FirebaseCrashlytics.instance.recordError(
          details.exception.runtimeType.toString(),
          details.stack,
          fatal: true,
        ),
      );
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(
        FirebaseCrashlytics.instance.recordError(
          error.runtimeType.toString(),
          stack,
          fatal: true,
        ),
      );
      return true;
    };
  }

  @override
  Future<String> getFcmToken() async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null) throw StateError('Push token unavailable');
    return token;
  }
}
