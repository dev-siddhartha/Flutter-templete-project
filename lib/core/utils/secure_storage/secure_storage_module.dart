import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

@module
abstract class SecureStorageModule {
  @lazySingleton
  FlutterSecureStorage get secureprefs {
    // Keychain items stay on this phone and are available after its first unlock.
    const iosOptions = IOSOptions(
      synchronizable: false,
      accessibility: KeychainAccessibility.first_unlock_this_device,
    );

    // Configure Android options
    const androidOptions = AndroidOptions();

    return const FlutterSecureStorage(
      aOptions: androidOptions,
      iOptions: iosOptions,
    );
  }
}
