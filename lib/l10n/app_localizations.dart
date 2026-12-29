import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_ne.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('ne'),
  ];

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @dark_mode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get dark_mode;

  /// No description provided for @press_back_for_exit.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit'**
  String get press_back_for_exit;

  /// No description provided for @app_title.
  ///
  /// In en, this message translates to:
  /// **'Flutter Template'**
  String get app_title;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @required_field.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get required_field;

  /// No description provided for @invalid_credentials.
  ///
  /// In en, this message translates to:
  /// **'Unable to sign in with these credentials'**
  String get invalid_credentials;

  /// No description provided for @offline_error.
  ///
  /// In en, this message translates to:
  /// **'You are offline'**
  String get offline_error;

  /// No description provided for @timeout_error.
  ///
  /// In en, this message translates to:
  /// **'The request timed out. Check its status before retrying.'**
  String get timeout_error;

  /// No description provided for @generic_error.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get generic_error;

  /// No description provided for @startup_failed.
  ///
  /// In en, this message translates to:
  /// **'Unable to start the app'**
  String get startup_failed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @not_found.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get not_found;

  /// No description provided for @device_warning_title.
  ///
  /// In en, this message translates to:
  /// **'This device may not be secure'**
  String get device_warning_title;

  /// No description provided for @device_unsafe_meaning.
  ///
  /// In en, this message translates to:
  /// **'This device failed a security check. Other apps could read or change what you do here.'**
  String get device_unsafe_meaning;

  /// No description provided for @device_warning_action.
  ///
  /// In en, this message translates to:
  /// **'You can continue, but you can\'t sign in on this device. To sign in, use a device that hasn\'t been modified.'**
  String get device_warning_action;

  /// No description provided for @device_warning_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue without signing in'**
  String get device_warning_continue;

  /// No description provided for @device_blocked_title.
  ///
  /// In en, this message translates to:
  /// **'You can\'t use your account on this device'**
  String get device_blocked_title;

  /// No description provided for @device_blocked_action.
  ///
  /// In en, this message translates to:
  /// **'Use a device that hasn\'t been modified, or sign out to continue without your account.'**
  String get device_blocked_action;

  /// No description provided for @device_blocked_sign_out.
  ///
  /// In en, this message translates to:
  /// **'Sign out and continue'**
  String get device_blocked_sign_out;

  /// No description provided for @app_blocked_title.
  ///
  /// In en, this message translates to:
  /// **'This app can\'t be opened'**
  String get app_blocked_title;

  /// No description provided for @app_blocked_meaning.
  ///
  /// In en, this message translates to:
  /// **'This copy of the app failed a security check.'**
  String get app_blocked_meaning;

  /// No description provided for @app_blocked_action.
  ///
  /// In en, this message translates to:
  /// **'Close any tools that change other apps, then install the app again from the official store.'**
  String get app_blocked_action;

  /// No description provided for @device_security_details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get device_security_details;

  /// No description provided for @device_risk_tampered.
  ///
  /// In en, this message translates to:
  /// **'The app was changed after release'**
  String get device_risk_tampered;

  /// No description provided for @device_risk_hooking.
  ///
  /// In en, this message translates to:
  /// **'A tool that can change apps is active'**
  String get device_risk_hooking;

  /// No description provided for @device_risk_debugger.
  ///
  /// In en, this message translates to:
  /// **'A debugging tool is connected to this app'**
  String get device_risk_debugger;

  /// No description provided for @device_risk_misconfigured.
  ///
  /// In en, this message translates to:
  /// **'This copy of the app is not set up correctly'**
  String get device_risk_misconfigured;

  /// No description provided for @device_risk_rooted.
  ///
  /// In en, this message translates to:
  /// **'The device is rooted or jailbroken'**
  String get device_risk_rooted;

  /// No description provided for @device_risk_emulator.
  ///
  /// In en, this message translates to:
  /// **'This is an emulator or simulator'**
  String get device_risk_emulator;

  /// No description provided for @device_risk_external_storage.
  ///
  /// In en, this message translates to:
  /// **'The app is installed on external storage'**
  String get device_risk_external_storage;

  /// No description provided for @device_risk_check_failed.
  ///
  /// In en, this message translates to:
  /// **'A security check could not run'**
  String get device_risk_check_failed;

  /// No description provided for @sign_in_device_not_secure.
  ///
  /// In en, this message translates to:
  /// **'You can\'t sign in because this device failed a security check'**
  String get sign_in_device_not_secure;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'ne'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'ne':
      return AppLocalizationsNe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
