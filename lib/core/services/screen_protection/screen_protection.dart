import 'package:flutter/services.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:injectable/injectable.dart';

/// Blocks screenshots and recording through ScreenSecurityChannel (.kt, .swift).
@lazySingleton
class ScreenProtection {
  static const _channel = MethodChannel('app/screen_security');

  bool? _wanted;
  Future<void> _pending = Future.value();

  /// Only a change reaches the platform, and changes are applied in order.
  Future<void> setEnabled(bool enabled) {
    if (_wanted == enabled) return _pending;
    _wanted = enabled;
    return _pending = _pending.then((_) => _apply(enabled));
  }

  Future<void> _apply(bool enabled) async {
    try {
      await _channel.invokeMethod<void>('setProtected', enabled);
    } catch (error) {
      // Forget the value so that the next screen change tries again.
      if (_wanted == enabled) _wanted = null;
      AppLogger.error('Screen protection change failed', error: error);
    }
  }
}
