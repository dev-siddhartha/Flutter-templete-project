import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service.dart';
import 'package:injectable/injectable.dart';

bool get _isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

@LazySingleton(as: SecureStorageService)
class SecureStorageServiceImpl implements SecureStorageReadFailureAware {
  SecureStorageServiceImpl(this._secureStorage);

  final FlutterSecureStorage _secureStorage;
  static const _keptOnDeviceKey = 'keychain_kept_on_device';
  Future<void> _last = Future<void>.value();

  /// Serializes migration with reads and writes so values cannot be overwritten
  /// by a stale snapshot while they are re-saved with new Keychain options.
  Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _last.then((_) => operation());
    _last = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  @override
  Future<void> writeSecureData({required String key, required String value}) =>
      _serial(() async {
        if (kIsWeb) {
          AppLogger.warning('Secure storage is unavailable on web');
          return;
        }
        try {
          await _secureStorage.write(key: key, value: value);
        } catch (error) {
          AppLogger.error(
            'Secure storage write failed for key $key',
            error: error,
          );
          rethrow;
        }
      });

  @override
  Future<String?> readSecureData({required String key}) =>
      _serial(() => _read(key, orThrow: false));

  @override
  Future<String?> readSecureDataOrThrow({required String key}) =>
      _serial(() => _read(key, orThrow: true));

  Future<String?> _read(String key, {required bool orThrow}) async {
    if (kIsWeb) {
      AppLogger.warning('Secure storage is unavailable on web');
      return null;
    }
    try {
      final value = await _secureStorage.read(key: key);
      return value == null || value.isEmpty ? null : value;
    } catch (error) {
      AppLogger.error('Secure storage read failed for key $key', error: error);
      if (orThrow) rethrow;
      return null;
    }
  }

  @override
  Future<void> writeBool({required String key, required bool value}) =>
      writeSecureData(key: key, value: value ? 'true' : 'false');

  @override
  Future<bool?> readBool({required String key}) async =>
      _decodeBoolean(await readSecureData(key: key));

  @override
  Future<bool?> readBoolOrThrow({required String key}) async =>
      _decodeBoolean(await readSecureDataOrThrow(key: key), strict: true);

  @override
  Future<void> deleteSecureData({required String key}) =>
      _serial(() => _delete(key));

  Future<void> _delete(String key) async {
    if (kIsWeb) {
      AppLogger.warning('Secure storage is unavailable on web');
      return;
    }
    try {
      if (!_isIOS) {
        await _secureStorage.delete(key: key);
        return;
      }

      // Clearing then deleting handles Keychain items left under older options.
      await _secureStorage.write(key: key, value: '');
      await _secureStorage.delete(key: key);
      final remaining = await _secureStorage.read(key: key);
      if (remaining != null && remaining.isNotEmpty) {
        await _secureStorage.delete(
          key: key,
          aOptions: const AndroidOptions(),
          iOptions: const IOSOptions(),
        );
        final verified = await _secureStorage.read(key: key);
        if (verified != null && verified.isNotEmpty) {
          throw StateError('Secure storage item could not be deleted');
        }
      }
    } catch (error) {
      AppLogger.error(
        'Secure storage delete failed for key $key',
        error: error,
      );
      rethrow;
    }
  }

  @override
  Future<void> deleteAllSecureData() => _serial(() async {
    if (kIsWeb) {
      AppLogger.warning('Secure storage is unavailable on web');
      return;
    }
    try {
      await _secureStorage.deleteAll();
    } catch (error) {
      AppLogger.error('Secure storage clear failed', error: error);
      rethrow;
    }
  });

  @override
  Future<void> forceClearToken({required String key}) =>
      _serial(() => _forceClear(key));

  Future<void> _forceClear(String key) async {
    if (kIsWeb) {
      AppLogger.warning('Secure storage is unavailable on web');
      return;
    }
    if (!_isIOS) {
      await _delete(key);
      return;
    }
    try {
      for (final options in const <IOSOptions>[
        IOSOptions(synchronizable: false),
        IOSOptions(synchronizable: true),
      ]) {
        await _secureStorage.delete(key: key, iOptions: options);
        await _secureStorage.write(key: key, value: '', iOptions: options);
        await _secureStorage.delete(key: key, iOptions: options);
        final remaining = await _secureStorage.read(
          key: key,
          iOptions: options,
        );
        if (remaining != null && remaining.isNotEmpty) {
          throw StateError('Secure storage item could not be force-cleared');
        }
      }
    } catch (error) {
      AppLogger.error(
        'Secure storage force-clear failed for key $key',
        error: error,
      );
      rethrow;
    }
  }

  @override
  Future<void> keepItemsOnDevice() => _serial(_keepItemsOnDevice);

  Future<void> _keepItemsOnDevice() async {
    if (!_isIOS) return;
    try {
      if (await _secureStorage.read(key: _keptOnDeviceKey) == 'true') return;
      final items = await _secureStorage.readAll();
      for (final entry in items.entries) {
        if (entry.key == _keptOnDeviceKey || entry.value.isEmpty) continue;
        await _secureStorage.write(key: entry.key, value: entry.value);
        var saved = await _secureStorage.read(key: entry.key);
        if (saved != entry.value) {
          await _secureStorage.write(key: entry.key, value: entry.value);
          saved = await _secureStorage.read(key: entry.key);
        }
        if (saved != entry.value) {
          throw StateError('Secure item could not be migrated to this device');
        }
      }
      await _secureStorage.write(key: _keptOnDeviceKey, value: 'true');
    } catch (error) {
      // Do not set the marker on failure; the next foreground launch retries.
      AppLogger.error('Device-only Keychain migration failed', error: error);
    }
  }
}

bool? _decodeBoolean(String? value, {bool strict = false}) {
  switch (value) {
    case 'true':
      return true;
    case 'false':
      return false;
    case null:
      return null;
    default:
      if (strict) throw const FormatException('Invalid secure boolean value');
      return null;
  }
}
