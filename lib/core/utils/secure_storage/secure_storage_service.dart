abstract class SecureStorageService {
  Future<void> writeSecureData({required String key, required String value});
  Future<String?> readSecureData({required String key});
  Future<void> writeBool({required String key, required bool value});
  Future<bool?> readBool({required String key});
  Future<bool?> readBoolOrThrow({required String key});
  Future<void> deleteSecureData({required String key});
  Future<void> deleteAllSecureData();

  /// Clears an item stored with current or legacy iOS Keychain options.
  Future<void> forceClearToken({required String key});

  /// Re-saves existing iOS items with the current device-only Keychain options.
  Future<void> keepItemsOnDevice();
}

/// Optional capability for callers that must distinguish a missing item from
/// a failed secure-storage read.
abstract interface class SecureStorageReadFailureAware
    extends SecureStorageService {
  Future<String?> readSecureDataOrThrow({required String key});
}
