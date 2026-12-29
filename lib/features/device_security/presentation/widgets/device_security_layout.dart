import 'package:flutter_template/core/services/device_integrity/device_security_result.dart';
import 'package:flutter_template/core/utils/app_imports.dart';
import 'package:flutter_template/core/utils/localization/localization_service.dart';

class DeviceSecurityLayout extends StatelessWidget {
  const DeviceSecurityLayout({
    super.key,
    required this.icon,
    required this.title,
    required this.meaning,
    required this.action,
    required this.result,
    this.button,
  });

  final IconData icon;
  final String title;
  final String meaning;
  final String action;
  final DeviceSecurityResult? result;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    final text = l10(context);
    // Several risks can share one text.
    final reasons = {
      for (final risk in result?.risks ?? const <DeviceRisk>{})
        _reason(text, risk),
    };
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: ScreenPadding(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    24.verticalSpace,
                    ExcludeSemantics(
                      child: Icon(
                        icon,
                        size: 56.r,
                        color: context.slds.colors.error,
                      ),
                    ),
                    16.verticalSpace,
                    Semantics(
                      header: true,
                      child: SldsText(
                        title,
                        variant: SldsTextVariant.heading3,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    24.verticalSpace,
                    SldsText(meaning),
                    16.verticalSpace,
                    SldsText(action),
                    if (reasons.isNotEmpty) ...[
                      24.verticalSpace,
                      SldsText(
                        text.device_security_details,
                        variant: SldsTextVariant.title1,
                      ),
                      for (final reason in reasons)
                        Padding(
                          padding: EdgeInsets.only(top: 8.h),
                          child: SldsText('• $reason'),
                        ),
                    ],
                    16.verticalSpace,
                  ],
                ),
              ),
              if (button != null) ...[button!, 16.verticalSpace],
            ],
          ),
        ),
      ),
    );
  }

  static String _reason(AppLocalizations text, DeviceRisk risk) =>
      switch (risk) {
        DeviceRisk.tamperedApp => text.device_risk_tampered,
        DeviceRisk.hookingTool ||
        DeviceRisk.injectedLibrary => text.device_risk_hooking,
        DeviceRisk.debugger => text.device_risk_debugger,
        DeviceRisk.misconfigured => text.device_risk_misconfigured,
        DeviceRisk.rooted => text.device_risk_rooted,
        DeviceRisk.emulator => text.device_risk_emulator,
        DeviceRisk.externalStorage => text.device_risk_external_storage,
        DeviceRisk.checkFailed => text.device_risk_check_failed,
      };
}
