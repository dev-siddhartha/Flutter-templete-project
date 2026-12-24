import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_template/app/di/injectable.dart';
import 'package:flutter_template/core/cubits/language_cubit/language_cubit.dart';
import 'package:flutter_template/core/cubits/theme_cubit/theme_cubit.dart';
import 'package:flutter_template/features/auth/presentation/bloc/auth_cubit/auth_cubit.dart';
import 'package:flutter_template/features/auth/presentation/bloc/login_bloc/login_bloc.dart';
import 'package:flutter_template/features/dashboard/presentation/bloc/bottom_nav_cubit/bottom_nav_cubit.dart';
import 'package:flutter_template/features/profile/presentation/bloc/profile_bloc/profile_bloc.dart';
import 'package:nested/nested.dart';

interface class ICoreBlocProvider {
  List<SingleChildWidget> get coreProviders => [
    BlocProvider.value(value: getIt<ThemeCubit>()),
    BlocProvider.value(value: getIt<LanguageCubit>()),
  ];
}

interface class IAuthBlocProvider {
  List<SingleChildWidget> get authProviders => [
    BlocProvider.value(value: getIt<LoginBloc>()),
    BlocProvider.value(value: getIt<AuthCubit>()),
  ];
}

interface class IDashboardBlocProvider {
  List<SingleChildWidget> get dashboardProviders => [
    BlocProvider.value(value: getIt<BottomNavCubit>()),
    BlocProvider.value(value: getIt<ProfileBloc>()),
  ];
}

interface class IGlobalBlocProvider {
  List<SingleChildWidget> get providers => [
    ...ICoreBlocProvider().coreProviders,
    ...IAuthBlocProvider().authProviders,
    ...IDashboardBlocProvider().dashboardProviders,
  ];
}

class GlobalBlocProvider extends IGlobalBlocProvider {}
