import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service.dart';
import 'package:injectable/injectable.dart';

/// Runs the legacy Keychain migration only while iOS is in the foreground.
@lazySingleton
class KeepItemsOnDevice with WidgetsBindingObserver {
  KeepItemsOnDevice(this._storage);

  final SecureStorageService _storage;
  bool _started = false;

  void start() {
    if (_started || kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    _started = true;
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      unawaited(_storage.keepItemsOnDevice());
      return;
    }
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_started || state != AppLifecycleState.resumed) return;
    _started = false;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_storage.keepItemsOnDevice());
  }
}
