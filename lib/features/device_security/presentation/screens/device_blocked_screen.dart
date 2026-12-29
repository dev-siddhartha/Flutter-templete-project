import 'package:flutter_template/core/services/device_integrity/device_security_result.dart';
import 'package:flutter_template/core/utils/app_imports.dart';
import 'package:flutter_template/core/utils/localization/localization_service.dart';
import 'package:flutter_template/features/device_security/presentation/widgets/device_security_layout.dart';

/// Blocks everyone when the app was changed, and signed-in users when the
/// device is unsafe. Only the second case can be left, by signing out.
class DeviceBlockedScreen extends StatefulWidget {
  const DeviceBlockedScreen({super.key, required this.result, this.onSignOut});

  final DeviceSecurityResult? result;
  final Future<void> Function()? onSignOut;

  @override
  State<DeviceBlockedScreen> createState() => _DeviceBlockedScreenState();
}

class _DeviceBlockedScreenState extends State<DeviceBlockedScreen> {
  bool _signingOut = false;

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await widget.onSignOut!();
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = l10(context);
    final appCompromised = widget.result?.appCompromised ?? true;
    return DeviceSecurityLayout(
      icon: Icons.security,
      title: appCompromised
          ? text.app_blocked_title
          : text.device_blocked_title,
      meaning: appCompromised
          ? text.app_blocked_meaning
          : text.device_unsafe_meaning,
      action: appCompromised
          ? text.app_blocked_action
          : text.device_blocked_action,
      result: widget.result,
      button: appCompromised || widget.onSignOut == null
          ? null
          : SldsButton(
              width: double.maxFinite,
              variant: SldsButtonVariant.secondary,
              onPressed: _signingOut ? null : _signOut,
              child: Text(text.device_blocked_sign_out),
            ),
    );
  }
}
