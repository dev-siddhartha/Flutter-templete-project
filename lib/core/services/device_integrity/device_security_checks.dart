import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';
import 'package:jailbreak_root_detection/jailbreak_root_detection.dart';

abstract interface class DeviceSecurityChecks {
  Future<List<JailbreakIssue>> deviceIssues();

  /// iOS only: whether the running bundle ID differs from [expectedBundleId].
  Future<bool> isBundleTampered(String expectedBundleId);

  /// A method of DeviceSecurityChannel.kt or DeviceSecurityChannel.swift.
  Future<T?> native<T>(String method);
}

@LazySingleton(as: DeviceSecurityChecks)
class PluginDeviceSecurityChecks implements DeviceSecurityChecks {
  const PluginDeviceSecurityChecks();

  static const _channel = MethodChannel('app/device_security');

  @override
  Future<List<JailbreakIssue>> deviceIssues() =>
      JailbreakRootDetection.instance.checkForIssues;

  @override
  Future<bool> isBundleTampered(String expectedBundleId) =>
      JailbreakRootDetection.instance.isTampered(expectedBundleId);

  @override
  Future<T?> native<T>(String method) => _channel.invokeMethod<T>(method);
}
