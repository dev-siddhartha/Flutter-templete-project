import 'package:equatable/equatable.dart';

enum DeviceRisk {
  // The app itself can't be trusted: nobody may use it.
  tamperedApp(compromisesApp: true),
  hookingTool(compromisesApp: true),
  injectedLibrary(compromisesApp: true),
  debugger(compromisesApp: true),
  misconfigured(compromisesApp: true),

  // The device is unsafe: signed-in users are blocked, others are warned.
  rooted,
  emulator,
  externalStorage,
  checkFailed;

  const DeviceRisk({this.compromisesApp = false});

  final bool compromisesApp;
}

class DeviceSecurityResult extends Equatable {
  const DeviceSecurityResult({
    this.risks = const {},
    this.failedChecks = const [],
    this.allowed = const {},
  });

  final Set<DeviceRisk> risks;

  /// Checks that couldn't answer. They add [DeviceRisk.checkFailed].
  final List<String> failedChecks;

  /// Unsafe-device findings that this debug build is set to accept. A finding
  /// that compromises the app can never be allowed.
  final Set<DeviceRisk> allowed;

  bool get appCompromised => risks.any((risk) => risk.compromisesApp);

  bool get deviceUnsafe =>
      risks.any((risk) => !risk.compromisesApp && !allowed.contains(risk));

  @override
  List<Object?> get props => [risks, failedChecks, allowed];
}
