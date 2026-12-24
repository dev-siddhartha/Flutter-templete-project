abstract interface class AbsFirebaseService {
  Future<void> initializeFirebase();
  Future<void> initializeFirebaseNotification();
  Future<void> initializeFirebaseCrashlytics();
  Future<String> getFcmToken();
}
