import 'dart:convert';

import 'package:flutter_template/core/constants/secured_storage_keys.dart';
import 'package:flutter_template/core/storage/cache/hive/hive_keys.dart';
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';

@singleton
class HiveInitializer {
  final SecureStorageService secureStorage;

  HiveInitializer(this.secureStorage);
  Future<void> init() async {
    // Documents is exposed to the iOS Files app/Finder; Application Support is not.
    final storageDir = await getApplicationSupportDirectory();

    Hive.init(storageDir.path);

    // Match the package JSON cache box type and keep it in app support.
    await Hive.openBox<dynamic>('api_cache');

    final key = await _getEncryptionKey();

    await Hive.openBox<Object?>(
      HiveBoxes.secure.name,
      encryptionCipher: HiveAesCipher(key),
    );
  }

  Future<List<int>> _getEncryptionKey() async {
    final storage = secureStorage;
    final key = storage is SecureStorageReadFailureAware
        ? await storage.readSecureDataOrThrow(key: SecureStorageKeys.hiveKey)
        : await storage.readSecureData(key: SecureStorageKeys.hiveKey);

    if (key == null) {
      final newKey = Hive.generateSecureKey();
      await secureStorage.writeSecureData(
        key: SecureStorageKeys.hiveKey,
        value: base64UrlEncode(newKey),
      );
      return newKey;
    }

    return base64Url.decode(key);
  }
}
