import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_template/core/constants/shared_prefs_keys.dart';
import 'package:flutter_template/core/storage/cache/hive/hive_keys.dart';
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service.dart';
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_service.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';

/// iOS keeps Keychain items after an uninstall. This removes what an earlier
/// install left behind, before anything reads it.
@lazySingleton
class ReinstallCleanup {
  ReinstallCleanup(this._preferences, this._storage);

  final SharedPrefsService _preferences;
  final SecureStorageService _storage;

  Future<void> run() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    const key = SharedPrefsKeys.hasLaunchedBefore;
    if (_preferences.getBool(key: key) ?? false) return;

    // Files go with an uninstall, so this one means the app was only updated.
    final directory = await getApplicationSupportDirectory();
    final updated = File(
      '${directory.path}/${HiveBoxes.secure.name}.hive',
    ).existsSync();
    if (!updated) await _storage.deleteAllSecureData();
    await _preferences.setBool(key: key, value: true);
  }
}
