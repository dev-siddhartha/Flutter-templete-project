import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_template/core/constants/shared_prefs_keys.dart';
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_service.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class LanguageCubit extends Cubit<Locale> {
  LanguageCubit(this._preferences) : super(const Locale('en'));
  final SharedPrefsService _preferences;
  static const supported = {'en', 'ne', 'ar'};

  Future<void> changeLocale(Locale locale) async {
    if (!supported.contains(locale.languageCode)) return;
    await _preferences.setString(
      key: SharedPrefsKeys.lang,
      value: locale.languageCode,
    );
    if (!isClosed) emit(locale);
  }

  void loadLocale() {
    final selected = _preferences.getString(key: SharedPrefsKeys.lang);
    if (selected != null && supported.contains(selected)) {
      emit(Locale(selected));
    }
  }
}
