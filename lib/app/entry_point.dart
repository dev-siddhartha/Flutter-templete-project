import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_template/app/app.dart';
import 'package:flutter_template/core/images/public_image_repository.dart';
import 'package:flutter_template/app/di/injectable.dart';
import 'package:flutter_template/app/router/route_config.dart';
import 'package:flutter_template/core/constants/environment_config.dart';
import 'package:flutter_template/core/cubits/language_cubit/language_cubit.dart';
import 'package:flutter_template/core/cubits/theme_cubit/theme_cubit.dart';
import 'package:flutter_template/core/services/device_integrity/device_integrity_logger.dart';
import 'package:flutter_template/core/services/firebase/firebase_service.dart';
import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:flutter_template/core/services/notification/notification_navigation_service.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/core/storage/cache/hive/hive_initializer.dart';
import 'package:flutter_template/core/utils/logger/app_logger.dart';
import 'package:flutter_template/core/utils/secure_storage/keep_items_on_device.dart';
import 'package:flutter_template/features/auth/auth.dart';
import 'package:flutter_template/l10n/app_localizations.dart';

enum EnvType { dev, uat, prod }

class EntryPoint {
  bool _initializing = false;
  Future<void> initializeApp({required EnvType envType}) async {
    if (_initializing) return;
    _initializing = true;
    WidgetsFlutterBinding.ensureInitialized();
    FlutterError.onError = (details) =>
        AppLogger.error('Flutter error', error: details.exception);
    PlatformDispatcher.instance.onError = (error, stack) {
      AppLogger.error('Unhandled error', error: error);
      return true;
    };
    ErrorWidget.builder = (_) => const Center(child: Icon(Icons.error_outline));
    try {
      if (appFlavor != null && appFlavor != envType.name) {
        throw StateError("Build flavor and entry point mismatch");
      }
      await configureDependencies();
      getIt<DeviceIntegrityLogger>().start();
      getIt<KeepItemsOnDevice>().start();
      final settings = getIt<EnvironmentConfig>();
      if (settings.appEnvironment != envType.name) {
        throw StateError('Environment mismatch');
      }
      await getIt<HiveInitializer>().init();
      final network = getIt<NetworkService>();
      final authSession = getIt<AuthSessionService>();
      await network.initializeNetworkService(sessionHandler: authSession);
      final session = getIt<SessionStore>();
      await session.load();
      if (session.tokens != null) {
        final restored = await authSession.restoreSession();
        if (restored.isLeft() && session.tokens != null) {
          throw StateError("Session restoration temporarily unavailable");
        }
      }
      await getIt<AbsFirebaseService>().initializeFirebase();
      getIt<ThemeCubit>().getThemeFromPreference();
      getIt<LanguageCubit>().loadLocale();
      final router = buildRouter(session);
      NotificationNavigationService.attachRouter(router);
      runApp(MyApp(router: router, images: getIt<PublicImageRepository>()));
    } catch (error) {
      AppLogger.error('App startup failed', error: error);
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
}
