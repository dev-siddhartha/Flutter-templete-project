import 'package:flutter_template/core/utils/app_imports.dart';
import 'package:flutter_template/features/history/history.dart';
import 'package:flutter_template/features/home/home.dart';
import 'package:flutter_template/features/profile/profile.dart';

class DashboardConstants {
  final Map<String, Widget> screenMap = {
    BottomNavString.home: const HomeScreen(),
    BottomNavString.history: const HistoryScreen(),
    BottomNavString.profile: const ProfileScreen(),
  };
}

class BottomNavString {
  static const String home = "Home";
  static const String history = "History";
  static const String profile = "Profile";
}
