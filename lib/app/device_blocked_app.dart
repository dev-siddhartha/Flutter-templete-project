import 'package:flutter_template/core/services/device_integrity/device_security_result.dart';
import 'package:flutter_template/core/utils/app_imports.dart';
import 'package:flutter_template/core/utils/theme/global_theme.dart';
import 'package:flutter_template/features/device_security/device_security.dart';

/// Runs instead of the app when the launch check blocks everyone.
class DeviceBlockedApp extends StatelessWidget {
  const DeviceBlockedApp({super.key, required this.result});

  final DeviceSecurityResult result;

  @override
  Widget build(BuildContext context) => ScreenUtilInit(
    designSize: const Size(390, 844),
    minTextAdapt: true,
    builder: (context, _) => MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.app_title,
      theme: GlobalTheme.lightThemeData,
      darkTheme: GlobalTheme.darkThemeData,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => SldsTheme(
        data: Theme.of(context).brightness == Brightness.dark
            ? AppTokenSet.dark()
            : AppTokenSet.light(),
        child: child!,
      ),
      home: DeviceBlockedScreen(result: result),
    ),
  );
}
