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
}
