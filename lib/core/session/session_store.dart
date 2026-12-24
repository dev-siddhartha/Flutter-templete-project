import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_template/core/constants/secured_storage_keys.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service.dart';
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_service.dart';
import 'package:flutter_template/core/constants/shared_prefs_keys.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:hive/hive.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class SessionStore extends ChangeNotifier {
  SessionStore(this._storage, this._preferences);
  final SecureStorageService _storage;
  final SharedPrefsService _preferences;
  SessionTokens? _tokens;
  SessionTokens? get tokens => _tokens;
  bool _validated = false;
  bool get isSignedIn => _validated && _tokens != null && !_tokens!.isExpired;
  int _generation = 0;
  int get generation => _generation;
  Future<void> _pending = Future.value();
  Timer? _expiry;

  Future<void> load() async {
    final storage = _storage;
    final raw = storage is SecureStorageReadFailureAware
        ? await storage.readSecureDataOrThrow(key: SecureStorageKeys.session)
        : await storage.readSecureData(key: SecureStorageKeys.session);
    if (raw != null) {
      try {
        _tokens = SessionTokens.fromStorage(jsonDecode(raw));
      } on FormatException {
        AppLogger.warning("Invalid stored session");
        _tokens = null;
      }
    }
    if (_tokens == null) {
      await clear();
      return;
    }
    // Old releases saved access decisions and personal data in preferences.
    await _preferences.removeKey(key: SharedPrefsKeys.isLoggedIn);
    await _preferences.removeKey(key: SharedPrefsKeys.userProfile);
    await _storage.deleteSecureData(key: SecureStorageKeys.accessToken);
    await _storage.deleteSecureData(key: SecureStorageKeys.refreshToken);
  }

  Future<void> _serialize(Future<void> Function() operation) {
    final next = _pending.then((_) => operation());
    _pending = next.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {
        AppLogger.error('Session storage operation failed', error: error);
      },
    );
    return next;
  }

  Future<bool> save(SessionTokens tokens, int expectedGeneration) async {
    var saved = false;
    await _serialize(() async {
      if (_generation != expectedGeneration || tokens.isExpired) return;
      await _storage.writeSecureData(
        key: SecureStorageKeys.session,
        value: jsonEncode(tokens.toStorage()),
      );
      if (_generation != expectedGeneration || tokens.isExpired) return;
      _tokens = tokens;
      _validated = true;
      _expiry?.cancel();
      final remaining = tokens.expiresAt.difference(DateTime.now().toUtc());
      _expiry = Timer(remaining.isNegative ? Duration.zero : remaining, () {
        _validated = false;
        notifyListeners();
      });
      saved = true;
      notifyListeners();
    });
    return saved;
  }

  Future<void> clear() {
    _generation++;
    _tokens = null;
    _validated = false;
    _expiry?.cancel();
    notifyListeners();
    return _serialize(() async {
      Object? failure;
      for (final step in <Future<void> Function()>[
        () => _storage.deleteSecureData(key: SecureStorageKeys.session),
        () => _storage.deleteSecureData(key: SecureStorageKeys.accessToken),
        () => _storage.deleteSecureData(key: SecureStorageKeys.refreshToken),
        () => _preferences.removeKey(key: SharedPrefsKeys.userProfile),
        () => _preferences.removeKey(key: SharedPrefsKeys.isLoggedIn),
        () async {
          if (Hive.isBoxOpen('api_cache')) {
            await Hive.box<dynamic>('api_cache').clear();
          }
        },
        () async {
          if (Hive.isBoxOpen('secure')) {
            await Hive.box<Object?>('secure').clear();
          }
        },
      ]) {
        try {
          await step();
        } catch (error) {
          failure = error;
          AppLogger.error('Session cleanup step failed', error: error);
        }
      }
      if (failure != null) throw StateError('Session cleanup incomplete');
    });
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }
}
