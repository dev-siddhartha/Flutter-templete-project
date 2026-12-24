import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_template/app/global_bloc_provider.dart';
import 'package:flutter_template/core/images/public_image_repository.dart';
import 'package:flutter_template/core/cubits/language_cubit/language_cubit.dart';
import 'package:flutter_template/core/cubits/theme_cubit/theme_cubit.dart';
import 'package:flutter_template/core/utils/app_imports.dart';
import 'package:flutter_template/core/utils/theme/global_theme.dart';
import 'package:go_router/go_router.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.router, required this.images});
  final GoRouter router;
  final PublicImageRepository images;

  @override
  Widget build(BuildContext context) =>
      RepositoryProvider<PublicImageRepository>.value(
        value: images,
        child: MultiBlocProvider(
          providers: GlobalBlocProvider().providers,
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (context, _) => BlocBuilder<ThemeCubit, ThemeMode>(
              builder: (context, mode) => BlocBuilder<LanguageCubit, Locale>(
                builder: (context, locale) => MaterialApp.router(
                  debugShowCheckedModeBanner: false,
                  onGenerateTitle: (context) =>
                      AppLocalizations.of(context)!.app_title,
                  theme: GlobalTheme.lightThemeData,
                  darkTheme: GlobalTheme.darkThemeData,
                  themeMode: mode,
                  routerConfig: router,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  locale: locale,
                  builder: (context, child) => SldsTheme(
                    data: Theme.of(context).brightness == Brightness.dark
                        ? AppTokenSet.dark()
                        : AppTokenSet.light(),
                    child: child!,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
