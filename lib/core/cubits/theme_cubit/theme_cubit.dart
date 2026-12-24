import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_template/core/constants/shared_prefs_keys.dart';
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_service.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._preferences) : super(ThemeMode.light);
  final SharedPrefsService _preferences;

  void getThemeFromPreference() {
    final selected = _preferences.getString(key: SharedPrefsKeys.theme);
    emit(switch (selected) {
      'Dark' => ThemeMode.dark,
      'System' => ThemeMode.system,
      _ => ThemeMode.light,
    });
  }

  Future<void> changeTheme(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
      ThemeMode.system => 'System',
    };
    await _preferences.setString(key: SharedPrefsKeys.theme, value: value);
    if (!isClosed) emit(mode);
  }
}
