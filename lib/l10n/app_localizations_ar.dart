// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get home => 'المنزل';

  @override
  String get history => 'التاريخ';

  @override
  String get profile => 'الملف الشخصي';

  @override
  String get language => 'لغة';

  @override
  String get theme => 'سمة';

  @override
  String get dark_mode => 'الوضع المظلم';

  @override
  String get press_back_for_exit => 'اضغط للخلف مرة أخرى للخروج';

  @override
  String get app_title => 'قالب فلاتر';

  @override
  String get username => 'اسم المستخدم';

  @override
  String get password => 'كلمة المرور';

  @override
  String get required_field => 'هذا الحقل مطلوب';

  @override
  String get invalid_credentials => 'تعذر تسجيل الدخول بهذه البيانات';

  @override
  String get offline_error => 'أنت غير متصل بالإنترنت';

  @override
  String get timeout_error =>
      'انتهت مهلة الطلب. تحقق من حالته قبل إعادة المحاولة.';

  @override
  String get generic_error => 'حدث خطأ. يرجى المحاولة مرة أخرى.';

  @override
  String get startup_failed => 'تعذر بدء التطبيق';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get not_found => 'الصفحة غير موجودة';

  @override
  String get device_warning_title => 'قد لا يكون هذا الجهاز آمنًا';

  @override
  String get device_unsafe_meaning =>
      'لم يجتز هذا الجهاز فحص الأمان. قد تتمكن تطبيقات أخرى من قراءة ما تفعله هنا أو تغييره.';

  @override
  String get device_warning_action =>
      'يمكنك المتابعة، لكن لا يمكنك تسجيل الدخول على هذا الجهاز. لتسجيل الدخول، استخدم جهازًا لم يتم تعديله.';

  @override
  String get device_warning_continue => 'المتابعة دون تسجيل الدخول';

  @override
  String get device_blocked_title => 'لا يمكنك استخدام حسابك على هذا الجهاز';

  @override
  String get device_blocked_action =>
      'استخدم جهازًا لم يتم تعديله، أو سجّل الخروج للمتابعة دون حسابك.';

  @override
  String get device_blocked_sign_out => 'تسجيل الخروج والمتابعة';

  @override
  String get app_blocked_title => 'لا يمكن فتح هذا التطبيق';

  @override
  String get app_blocked_meaning => 'لم تجتز هذه النسخة من التطبيق فحص الأمان.';

  @override
  String get app_blocked_action =>
      'أغلق أي أدوات تغيّر التطبيقات الأخرى، ثم أعد تثبيت التطبيق من المتجر الرسمي.';

  @override
  String get device_security_details => 'التفاصيل';

  @override
  String get device_risk_tampered => 'تم تغيير التطبيق بعد إصداره';

  @override
  String get device_risk_hooking => 'توجد أداة نشطة يمكنها تغيير التطبيقات';

  @override
  String get device_risk_debugger => 'أداة تصحيح أخطاء متصلة بهذا التطبيق';

  @override
  String get device_risk_misconfigured =>
      'لم يتم إعداد هذه النسخة من التطبيق بشكل صحيح';

  @override
  String get device_risk_rooted => 'الجهاز مكسور الحماية';

  @override
  String get device_risk_emulator => 'هذا محاكي وليس جهازًا حقيقيًا';

  @override
  String get device_risk_external_storage =>
      'التطبيق مثبّت على وحدة تخزين خارجية';

  @override
  String get device_risk_check_failed => 'تعذّر إجراء فحص الأمان';

  @override
  String get sign_in_device_not_secure =>
      'لا يمكنك تسجيل الدخول لأن هذا الجهاز لم يجتز فحص الأمان';
}
