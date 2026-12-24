import 'package:flutter/services.dart';
import 'package:flutter_template/core/utils/app_imports.dart';
import 'package:flutter_template/core/utils/localization/localization_service.dart';
import 'package:flutter_template/core/widgets/show_toast.dart';

class AppExitAlert extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPop;
  final bool isToDisplayExitMessage;
  final VoidCallback? optionalWillPopFunction;

  const AppExitAlert({
    super.key,
    required this.child,
    this.onPop,
    this.isToDisplayExitMessage = true,
    this.optionalWillPopFunction,
  });

  @override
  State<AppExitAlert> createState() => _AppExitAlertState();
}

class _AppExitAlertState extends State<AppExitAlert> {
  DateTime? _lastBackPressTime;

  void _showExitToast() {
    AppToast.showToast(l10(context).press_back_for_exit);
  }

  Future<void> _exitApp() async {
    await SystemChannels.platform.invokeMethod<void>('SystemNavigator.pop');
  }

  Future<void> _handleBackPress() async {
    final DateTime now = DateTime.now();
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      _showExitToast();
    } else {
      widget.onPop?.call();
      await _exitApp();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (widget.isToDisplayExitMessage) {
          await _handleBackPress();
        }
        widget.optionalWillPopFunction?.call();
      },
      child: widget.child,
    );
  }
}
