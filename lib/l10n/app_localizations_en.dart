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
}
