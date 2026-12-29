import 'package:flutter_template/core/services/device_integrity/device_security_result.dart';
import 'package:flutter_template/core/utils/app_imports.dart';
import 'package:flutter_template/core/utils/localization/localization_service.dart';
import 'package:flutter_template/features/device_security/presentation/widgets/device_security_layout.dart';

/// Shown to a user who isn't signed in, on a device that failed its checks.
class DeviceWarningScreen extends StatelessWidget {
  const DeviceWarningScreen({
    super.key,
    required this.result,
    required this.onContinue,
  });

  final DeviceSecurityResult? result;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => DeviceSecurityLayout(
    icon: Icons.warning_amber_rounded,
    title: l10(context).device_warning_title,
    meaning: l10(context).device_unsafe_meaning,
    action: l10(context).device_warning_action,
    result: result,
    button: SldsButton(
      width: double.maxFinite,
      onPressed: onContinue,
      child: Text(l10(context).device_warning_continue),
    ),
  );
}
