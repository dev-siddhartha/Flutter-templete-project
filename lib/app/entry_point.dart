import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_template/app/app.dart';
import 'package:flutter_template/core/images/public_image_repository.dart';
import 'package:flutter_template/app/di/injectable.dart';
import 'package:flutter_template/app/device_blocked_app.dart';
import 'package:flutter_template/app/notification_permission_prompt.dart';
import 'package:flutter_template/app/router/route_config.dart';
import 'package:flutter_template/app/screen_protection_policy.dart';
import 'package:flutter_template/core/constants/environment_config.dart';
import 'package:flutter_template/core/cubits/language_cubit/language_cubit.dart';
import 'package:flutter_template/core/cubits/theme_cubit/theme_cubit.dart';
import 'package:flutter_template/core/services/device_integrity/device_integrity_service.dart';
import 'package:flutter_template/core/services/device_integrity/device_integrity_state.dart';
import 'package:flutter_template/core/services/firebase/crash_reporter.dart';
import 'package:flutter_template/core/services/firebase/firebase_service.dart';
import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:flutter_template/core/services/notification/notification_navigation_service.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/storage/cache/hive/hive_initializer.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:flutter_template/core/utils/secure_storage/keep_items_on_device.dart';
import 'package:flutter_template/core/utils/secure_storage/reinstall_cleanup.dart';
import 'package:flutter_template/features/auth/auth.dart';
import 'package:flutter_template/l10n/app_localizations.dart';

enum EnvType { dev, uat, prod }

class EntryPoint {
  EntryPoint({@visibleForTesting this._configure = configureDependencies});

  final Future<void> Function() _configure;
  bool _initializing = false;
  Future<void> initializeApp({required EnvType envType}) async {
    if (_initializing) return;
    _initializing = true;
    WidgetsFlutterBinding.ensureInitialized();
    FlutterError.onError = (details) => AppLogger.error(
      'Flutter error',
      error: details.exception,
      stack: details.stack,
      fatal: true,
    );
    PlatformDispatcher.instance.onError = (error, stack) {
      AppLogger.error(
        'Unhandled error',
        error: error,
        stack: stack,
        fatal: true,
      );
      return true;
    };
    ErrorWidget.builder = (_) => const Center(child: Icon(Icons.error_outline));
    try {
      if (appFlavor != null && appFlavor != envType.name) {
        throw StateError("Build flavor and entry point mismatch");
      }
      await _configure();
      final settings = getIt<EnvironmentConfig>();
      if (settings.appEnvironment != envType.name) {
        throw StateError('Environment mismatch');
      }
      final integrity = getIt<DeviceIntegrityService>();
      final device = await integrity.checkAtLaunch();
      if (device.appCompromised) {
        // Nothing else starts: no storage, session or network.
        runApp(DeviceBlockedApp(result: device));
        await integrity.reportLaunch();
        return;
      }
      final firebase = getIt<AbsFirebaseService>();
      _inBackground('Crash reporting', firebase.initializeFirebaseCrashlytics);
      await getIt<ReinstallCleanup>().run();
      getIt<KeepItemsOnDevice>().start();
      await getIt<HiveInitializer>().init();
      final network = getIt<NetworkService>();
      final authSession = getIt<AuthSessionService>();
      await network.initializeNetworkService(sessionHandler: authSession);
      final session = getIt<SessionStore>();
      await session.load();
      if (session.tokens != null) await authSession.restoreSession();
      unawaited(integrity.reportLaunch());
      getIt<ThemeCubit>().getThemeFromPreference();
      getIt<LanguageCubit>().loadLocale();
      final router = buildRouter(session, getIt<DeviceIntegrityState>());
      NotificationNavigationService.attachRouter(router);
      getIt<ScreenProtectionPolicy>().start();
      runApp(MyApp(router: router, images: getIt<PublicImageRepository>()));
      integrity.watchForeground();
      _inBackground('Notifications', firebase.initializeFirebaseNotification);
      getIt<NotificationPermissionPrompt>().start();
    } catch (error, stack) {
      AppLogger.error('App startup failed', error: error, stack: stack);
      _inBackground('Crash reporting', CrashReporter.start);
      try {
        await getIt.reset();
      } catch (error) {
        AppLogger.error("Startup cleanup failed", error: error);
      }
      runApp(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(AppLocalizations.of(context)!.startup_failed),
                    FilledButton(
                      onPressed: () async => initializeApp(envType: envType),
                      child: Text(AppLocalizations.of(context)!.retry),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    } finally {
      _initializing = false;
    }
  }

  /// The app works without these, so they never delay or stop it.
  void _inBackground(String name, Future<void> Function() start) =>
      unawaited(() async {
        try {
          await start();
        } catch (error, stack) {
          AppLogger.error('$name did not start', error: error, stack: stack);
        }
      }());
}
