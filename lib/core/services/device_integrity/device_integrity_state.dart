import 'package:flutter/foundation.dart';
import 'package:flutter_template/core/services/device_integrity/device_security_result.dart';
import 'package:injectable/injectable.dart';

enum DeviceIntegrityScreen { none, warning, blocked }

/// The latest device check and what it allows. The router listens to it.
@lazySingleton
class DeviceIntegrityState extends ChangeNotifier {
  DeviceSecurityResult? _result;
  bool _warningAccepted = false;

  DeviceSecurityResult? get result => _result;

  void update(DeviceSecurityResult result) {
    if (result == _result) return;
    _result = result;
    notifyListeners();
  }

  void acceptWarning() {
    if (_warningAccepted) return;
    _warningAccepted = true;
    notifyListeners();
  }

  /// Also false before the first check has finished.
  bool get signInAllowed {
    final result = _result;
    return result != null && !result.appCompromised && !result.deviceUnsafe;
  }

  DeviceIntegrityScreen screenFor({required bool signedIn}) {
    final result = _result;
    if (result == null || result.appCompromised) {
      return DeviceIntegrityScreen.blocked;
    }
    if (!result.deviceUnsafe) return DeviceIntegrityScreen.none;
    if (signedIn) return DeviceIntegrityScreen.blocked;
    return _warningAccepted
        ? DeviceIntegrityScreen.none
        : DeviceIntegrityScreen.warning;
  }

  @disposeMethod
  @override
  void dispose() => super.dispose();
}
