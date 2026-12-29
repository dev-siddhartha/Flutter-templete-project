// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Nepali (`ne`).
class AppLocalizationsNe extends AppLocalizations {
  AppLocalizationsNe([String locale = 'ne']) : super(locale);

  @override
  String get login => 'लगइन';

  @override
  String get logout => 'लगआउट';

  @override
  String get home => 'घर';

  @override
  String get history => 'इतिहास';

  @override
  String get profile => 'प्रोफाइल';

  @override
  String get language => 'भाषा';

  @override
  String get theme => 'विषयवस्तु';

  @override
  String get dark_mode => 'गाढा मोड';

  @override
  String get press_back_for_exit => 'निस्कन फेरि पछाडि थिच्नुहोस्';

  @override
  String get app_title => 'फ्लटर टेम्प्लेट';

  @override
  String get username => 'प्रयोगकर्ता नाम';

  @override
  String get password => 'पासवर्ड';

  @override
  String get required_field => 'यो फिल्ड आवश्यक छ';

  @override
  String get invalid_credentials => 'यी विवरणबाट साइन इन गर्न सकिएन';

  @override
  String get offline_error => 'तपाईं अफलाइन हुनुहुन्छ';

  @override
  String get timeout_error =>
      'अनुरोधको समय सकियो। फेरि प्रयास गर्नुअघि स्थिति जाँच्नुहोस्।';

  @override
  String get generic_error => 'केही समस्या भयो। फेरि प्रयास गर्नुहोस्।';

  @override
  String get startup_failed => 'एप सुरु गर्न सकिएन';

  @override
  String get retry => 'फेरि प्रयास गर्नुहोस्';

  @override
  String get not_found => 'पृष्ठ भेटिएन';

  @override
  String get device_warning_title => 'यो यन्त्र सुरक्षित नहुन सक्छ';

  @override
  String get device_unsafe_meaning =>
      'यो यन्त्र सुरक्षा जाँचमा असफल भयो। अन्य एपहरूले तपाईंले यहाँ गर्ने काम हेर्न वा बदल्न सक्छन्।';

  @override
  String get device_warning_action =>
      'तपाईं जारी राख्न सक्नुहुन्छ, तर यो यन्त्रमा साइन इन गर्न सक्नुहुन्न। साइन इन गर्न परिमार्जन नगरिएको यन्त्र प्रयोग गर्नुहोस्।';

  @override
  String get device_warning_continue => 'साइन इन नगरी जारी राख्नुहोस्';

  @override
  String get device_blocked_title =>
      'तपाईं यो यन्त्रमा आफ्नो खाता प्रयोग गर्न सक्नुहुन्न';

  @override
  String get device_blocked_action =>
      'परिमार्जन नगरिएको यन्त्र प्रयोग गर्नुहोस्, वा खाता बिना जारी राख्न साइन आउट गर्नुहोस्।';

  @override
  String get device_blocked_sign_out => 'साइन आउट गरी जारी राख्नुहोस्';

  @override
  String get app_blocked_title => 'यो एप खोल्न सकिँदैन';

  @override
  String get app_blocked_meaning => 'एपको यो प्रति सुरक्षा जाँचमा असफल भयो।';

  @override
  String get app_blocked_action =>
      'अन्य एप परिवर्तन गर्ने उपकरणहरू बन्द गर्नुहोस्, अनि आधिकारिक स्टोरबाट एप फेरि इन्स्टल गर्नुहोस्।';

  @override
  String get device_security_details => 'विवरण';

  @override
  String get device_risk_tampered => 'एप जारी भएपछि परिवर्तन गरिएको छ';

  @override
  String get device_risk_hooking => 'एप परिवर्तन गर्न सक्ने उपकरण सक्रिय छ';

  @override
  String get device_risk_debugger => 'यो एपमा डिबगिङ उपकरण जोडिएको छ';

  @override
  String get device_risk_misconfigured =>
      'एपको यो प्रति सही रूपमा सेटअप गरिएको छैन';

  @override
  String get device_risk_rooted => 'यन्त्र रुट वा जेलब्रेक गरिएको छ';

  @override
  String get device_risk_emulator => 'यो इमुलेटर वा सिमुलेटर हो';

  @override
  String get device_risk_external_storage =>
      'एप बाह्य भण्डारणमा इन्स्टल गरिएको छ';

  @override
  String get device_risk_check_failed => 'सुरक्षा जाँच चल्न सकेन';

  @override
  String get sign_in_device_not_secure =>
      'यो यन्त्र सुरक्षा जाँचमा असफल भएकाले साइन इन गर्न सकिँदैन';
}
