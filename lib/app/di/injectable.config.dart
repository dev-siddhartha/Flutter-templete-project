// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:flutter_template/app/notification_permission_prompt.dart'
    as _i483;
import 'package:flutter_template/app/screen_protection_policy.dart' as _i964;
import 'package:flutter_template/core/constants/environment_config.dart'
    as _i930;
import 'package:flutter_template/core/cubits/language_cubit/language_cubit.dart'
    as _i1016;
import 'package:flutter_template/core/cubits/theme_cubit/theme_cubit.dart'
    as _i1036;
import 'package:flutter_template/core/images/public_image_repository.dart'
    as _i562;
import 'package:flutter_template/core/images/public_image_repository_impl.dart'
    as _i23;
import 'package:flutter_template/core/services/device_integrity/device_integrity_service.dart'
    as _i518;
import 'package:flutter_template/core/services/device_integrity/device_integrity_state.dart'
    as _i933;
import 'package:flutter_template/core/services/device_integrity/device_security_checks.dart'
    as _i62;
import 'package:flutter_template/core/services/device_integrity/device_security_service.dart'
    as _i867;
import 'package:flutter_template/core/services/device_integrity/security_event_reporter.dart'
    as _i1034;
import 'package:flutter_template/core/services/firebase/firebase_service.dart'
    as _i646;
import 'package:flutter_template/core/services/firebase/firebase_service_impl.dart'
    as _i1012;
import 'package:flutter_template/core/services/network_service/network_service.dart'
    as _i507;
import 'package:flutter_template/core/services/network_service/network_service_impl.dart'
    as _i729;
import 'package:flutter_template/core/services/notification/notification_service.dart'
    as _i722;
import 'package:flutter_template/core/services/screen_protection/screen_protection.dart'
    as _i59;
import 'package:flutter_template/core/session/session_store.dart' as _i425;
import 'package:flutter_template/core/session/sign_in_session.dart' as _i499;
import 'package:flutter_template/core/session/sign_in_session_impl.dart'
    as _i180;
import 'package:flutter_template/core/storage/cache/hive/hive_initializer.dart'
    as _i225;
import 'package:flutter_template/core/utils/localization/localization_service.dart'
    as _i461;
import 'package:flutter_template/core/utils/navigation_service.dart' as _i561;
import 'package:flutter_template/core/utils/secure_storage/keep_items_on_device.dart'
    as _i169;
import 'package:flutter_template/core/utils/secure_storage/reinstall_cleanup.dart'
    as _i184;
import 'package:flutter_template/core/utils/secure_storage/secure_storage_module.dart'
    as _i388;
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service.dart'
    as _i106;
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service_impl.dart'
    as _i165;
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_module.dart'
    as _i781;
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_service.dart'
    as _i698;
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_service_impl.dart'
    as _i440;
import 'package:flutter_template/features/auth/data/auth_repository_impl.dart'
    as _i712;
import 'package:flutter_template/features/auth/data/auth_session_service_impl.dart'
    as _i868;
import 'package:flutter_template/features/auth/domain/auth_repository.dart'
    as _i921;
import 'package:flutter_template/features/auth/domain/auth_session_service.dart'
    as _i665;
import 'package:flutter_template/features/auth/presentation/bloc/auth_cubit/auth_cubit.dart'
    as _i237;
import 'package:flutter_template/features/auth/presentation/bloc/login_bloc/login_bloc.dart'
    as _i385;
import 'package:flutter_template/features/dashboard/dashboard.dart' as _i66;
import 'package:flutter_template/features/dashboard/presentation/bloc/bottom_nav_cubit/bottom_nav_cubit.dart'
    as _i771;
import 'package:flutter_template/features/profile/data/profile_repository_impl.dart'
    as _i61;
import 'package:flutter_template/features/profile/domain/profile_repository.dart'
    as _i242;
import 'package:flutter_template/features/profile/presentation/bloc/profile_bloc/profile_bloc.dart'
    as _i1015;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:shared_preferences/shared_preferences.dart' as _i460;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final sharedPrefsModule = _$SharedPrefsModule();
    final secureStorageModule = _$SecureStorageModule();
    await gh.factoryAsync<_i460.SharedPreferences>(
      () => sharedPrefsModule.prefs,
      preResolve: true,
    );
    gh.singleton<_i930.EnvironmentConfig>(() => _i930.EnvironmentConfig());
    gh.lazySingleton<_i933.DeviceIntegrityState>(
      () => _i933.DeviceIntegrityState(),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i722.NotificationService>(
      () => _i722.NotificationService(),
    );
    gh.lazySingleton<_i59.ScreenProtection>(() => _i59.ScreenProtection());
    gh.lazySingleton<_i461.LocalizationService>(
      () => _i461.LocalizationService(),
    );
    gh.lazySingleton<_i561.NavigationService>(() => _i561.NavigationService());
    gh.lazySingleton<_i558.FlutterSecureStorage>(
      () => secureStorageModule.secureprefs,
    );
    gh.lazySingleton<_i1034.SecurityEventReporter>(
      () => const _i1034.CrashlyticsSecurityEventReporter(),
    );
    gh.lazySingleton<_i62.DeviceSecurityChecks>(
      () => const _i62.PluginDeviceSecurityChecks(),
    );
    gh.lazySingleton<_i698.SharedPrefsService>(
      () => _i440.SharedPrefsServiceImpl(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i646.AbsFirebaseService>(
      () => _i1012.FirebaseServiceImpl(gh<_i722.NotificationService>()),
    );
    gh.lazySingleton<_i106.SecureStorageService>(
      () => _i165.SecureStorageServiceImpl(gh<_i558.FlutterSecureStorage>()),
    );
    gh.lazySingleton<_i169.KeepItemsOnDevice>(
      () => _i169.KeepItemsOnDevice(gh<_i106.SecureStorageService>()),
    );
    gh.singleton<_i225.HiveInitializer>(
      () => _i225.HiveInitializer(gh<_i106.SecureStorageService>()),
    );
    gh.lazySingleton<_i867.DeviceSecurityService>(
      () => _i867.DeviceSecurityService(
        gh<_i930.EnvironmentConfig>(),
        gh<_i62.DeviceSecurityChecks>(),
      ),
    );
    gh.lazySingleton<_i425.SessionStore>(
      () => _i425.SessionStore(
        gh<_i106.SecureStorageService>(),
        gh<_i698.SharedPrefsService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i184.ReinstallCleanup>(
      () => _i184.ReinstallCleanup(
        gh<_i698.SharedPrefsService>(),
        gh<_i106.SecureStorageService>(),
      ),
    );
    gh.lazySingleton<_i483.NotificationPermissionPrompt>(
      () => _i483.NotificationPermissionPrompt(
        gh<_i425.SessionStore>(),
        gh<_i646.AbsFirebaseService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i507.NetworkService>(
      () => _i729.NetworkServiceImpl(
        gh<_i930.EnvironmentConfig>(),
        gh<_i425.SessionStore>(),
      ),
    );
    gh.lazySingleton<_i518.DeviceIntegrityService>(
      () => _i518.DeviceIntegrityService(
        gh<_i867.DeviceSecurityService>(),
        gh<_i933.DeviceIntegrityState>(),
        gh<_i425.SessionStore>(),
        gh<_i1034.SecurityEventReporter>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i771.BottomNavCubit>(
      () => _i771.BottomNavCubit(gh<_i425.SessionStore>()),
    );
    gh.lazySingleton<_i1016.LanguageCubit>(
      () => _i1016.LanguageCubit(gh<_i698.SharedPrefsService>()),
    );
    gh.lazySingleton<_i1036.ThemeCubit>(
      () => _i1036.ThemeCubit(gh<_i698.SharedPrefsService>()),
    );
    gh.lazySingleton<_i921.AuthRepository>(
      () => _i712.AuthRepositoryImpl(gh<_i507.NetworkService>()),
    );
    gh.lazySingleton<_i499.SignInSession>(
      () => _i180.SignInSessionImpl(
        gh<_i425.SessionStore>(),
        gh<_i933.DeviceIntegrityState>(),
      ),
    );
    gh.lazySingleton<_i665.AuthSessionService>(
      () => _i868.AuthSessionServiceImpl(
        gh<_i921.AuthRepository>(),
        gh<_i425.SessionStore>(),
      ),
    );
    gh.lazySingleton<_i385.LoginBloc>(
      () => _i385.LoginBloc(
        gh<_i921.AuthRepository>(),
        gh<_i499.SignInSession>(),
      ),
    );
    gh.lazySingleton<_i242.ProfileRepository>(
      () => _i61.ProfileRepositoryImpl(gh<_i507.NetworkService>()),
    );
    gh.lazySingleton<_i964.ScreenProtectionPolicy>(
      () => _i964.ScreenProtectionPolicy(
        gh<_i561.NavigationService>(),
        gh<_i66.BottomNavCubit>(),
        gh<_i59.ScreenProtection>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i562.PublicImageRepository>(
      () => _i23.PublicImageRepositoryImpl(gh<_i507.NetworkService>()),
    );
    gh.lazySingleton<_i237.AuthCubit>(
      () => _i237.AuthCubit(gh<_i665.AuthSessionService>()),
    );
    gh.lazySingleton<_i1015.ProfileBloc>(
      () => _i1015.ProfileBloc(
        gh<_i242.ProfileRepository>(),
        gh<_i425.SessionStore>(),
      ),
    );
    return this;
  }
}

class _$SharedPrefsModule extends _i781.SharedPrefsModule {}

class _$SecureStorageModule extends _i388.SecureStorageModule {}
