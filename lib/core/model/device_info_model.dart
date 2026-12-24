class DeviceInfoModel {
  const DeviceInfoModel({
    required this.deviceModel,
    required this.deviceOs,
    required this.deviceFingerPrint,
    required this.deviceName,
    required this.deviceOsName,
    required this.deviceOsVersion,
    required this.deviceSDKVersion,
    required this.deviceBrand,
    required this.isPhysicalDevice,
    required this.appInstallerStore,
    required this.appPackageName,
    required this.appName,
    required this.appBuildSignature,
    required this.appVersion,
  });
  final String deviceModel;
  final String deviceOs;
  final String deviceFingerPrint;
  final String deviceName;
  final String deviceOsName;
  final String deviceOsVersion;
  final String deviceSDKVersion;
  final String deviceBrand;
  final bool isPhysicalDevice;
  final String appInstallerStore;
  final String appPackageName;
  final String appName;
  final String appBuildSignature;
  final String appVersion;
}
