abstract interface class AbsFirebaseService {
  Future<void> initializeFirebaseCrashlytics();
  Future<void> initializeFirebaseNotification();
  Future<void> requestNotificationPermission();
  Future<String> getFcmToken();
}
