// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get login => 'Login';

  @override
  String get logout => 'Logout';

  @override
  String get home => 'Home';

  @override
  String get history => 'History';

  @override
  String get profile => 'Profile';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get dark_mode => 'Dark Mode';

  @override
  String get press_back_for_exit => 'Press back again to exit';

  @override
  String get app_title => 'Flutter Template';

  @override
  String get username => 'Username';

  @override
  String get password => 'Password';

  @override
  String get required_field => 'This field is required';

  @override
  String get invalid_credentials => 'Unable to sign in with these credentials';

  @override
  String get offline_error => 'You are offline';

  @override
  String get timeout_error =>
      'The request timed out. Check its status before retrying.';

  @override
  String get generic_error => 'Something went wrong. Please try again.';

  @override
  String get startup_failed => 'Unable to start the app';

  @override
  String get retry => 'Retry';

  @override
  String get not_found => 'Page not found';

  @override
  String get device_warning_title => 'This device may not be secure';

  @override
  String get device_unsafe_meaning =>
      'This device failed a security check. Other apps could read or change what you do here.';

  @override
  String get device_warning_action =>
      'You can continue, but you can\'t sign in on this device. To sign in, use a device that hasn\'t been modified.';

  @override
  String get device_warning_continue => 'Continue without signing in';

  @override
  String get device_blocked_title =>
      'You can\'t use your account on this device';

  @override
  String get device_blocked_action =>
      'Use a device that hasn\'t been modified, or sign out to continue without your account.';

  @override
  String get device_blocked_sign_out => 'Sign out and continue';

  @override
  String get app_blocked_title => 'This app can\'t be opened';

  @override
  String get app_blocked_meaning =>
      'This copy of the app failed a security check.';

  @override
  String get app_blocked_action =>
      'Close any tools that change other apps, then install the app again from the official store.';

  @override
  String get device_security_details => 'Details';

  @override
  String get device_risk_tampered => 'The app was changed after release';

  @override
  String get device_risk_hooking => 'A tool that can change apps is active';

  @override
  String get device_risk_debugger =>
      'A debugging tool is connected to this app';

  @override
  String get device_risk_misconfigured =>
      'This copy of the app is not set up correctly';

  @override
  String get device_risk_rooted => 'The device is rooted or jailbroken';

  @override
  String get device_risk_emulator => 'This is an emulator or simulator';

  @override
  String get device_risk_external_storage =>
      'The app is installed on external storage';

  @override
  String get device_risk_check_failed => 'A security check could not run';

  @override
  String get sign_in_device_not_secure =>
      'You can\'t sign in because this device failed a security check';
}
