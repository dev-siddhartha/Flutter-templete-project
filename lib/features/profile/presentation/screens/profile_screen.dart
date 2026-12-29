import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Unit;
import 'package:flutter_template/core/cubits/language_cubit/language_cubit.dart';
import 'package:flutter_template/core/cubits/theme_cubit/theme_cubit.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/utils/app_imports.dart';
import 'package:flutter_template/core/utils/localization/localization_service.dart';
import 'package:flutter_template/core/widgets/app_bar_widget.dart';
import 'package:flutter_template/core/widgets/show_toast.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';
import 'package:flutter_template/features/auth/auth.dart';
import 'package:flutter_template/features/profile/presentation/bloc/profile_bloc/profile_bloc.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ProfileBloc>().add(const GetProfileEvent());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBarWidget(title: l10(context).profile),
    body: ScreenPadding(
      child: ListView(
        children: [
          BlocBuilder<ProfileBloc, ProfileState>(
            builder: (context, state) {
              final profile = state.detailState.data;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (profile != null) ...[
                    SldsText('${profile.firstName} ${profile.lastName}'),
                    SldsText(profile.email),
                  ],
                  if (state.detailState is NormalLoadingState)
                    const LinearProgressIndicator(),
                  if (state.detailState is NormalFailureState) ...[
                    SldsText(l10(context).generic_error),
                    SldsButton(
                      onPressed: () =>
                          context.read<ProfileBloc>().add(GetProfileEvent()),
                      child: Text(l10(context).retry),
                    ),
                  ],
                ],
              );
            },
          ),
          BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, mode) => SwitchListTile(
              title: SldsText(l10(context).dark_mode),
              value: mode == ThemeMode.dark,
              onChanged: (value) async => context
                  .read<ThemeCubit>()
                  .changeTheme(value ? ThemeMode.dark : ThemeMode.light),
            ),
          ),
          BlocBuilder<LanguageCubit, Locale>(
            builder: (context, locale) => ListTile(
              title: SldsText(l10(context).language),
              trailing: DropdownButton<AppLanguage>(
                value: AppLanguage.values.firstWhere(
                  (lang) => lang.locale == locale,
                  orElse: () => AppLanguage.english,
                ),
                items: AppLanguage.values
                    .map(
                      (lang) => DropdownMenuItem(
                        value: lang,
                        child: SldsText(lang.label),
                      ),
                    )
                    .toList(),
                onChanged: (lang) async {
                  if (lang != null) {
                    await context.read<LanguageCubit>().changeLocale(
                      lang.locale,
                    );
                  }
                },
              ),
            ),
          ),
          BlocConsumer<AuthCubit, NormalState<Unit>>(
            listener: (context, state) {
              if (state case NormalFailureState<Unit>(
                failure: final failure?,
              )) {
                AppToast.showToast(switch (failure.code) {
                  FailureCode.offline => l10(context).offline_error,
                  FailureCode.timeout => l10(context).timeout_error,
                  _ => l10(context).generic_error,
                }, toastType: ToastType.error);
              }
            },
            builder: (context, state) {
              final loading = state is NormalLoadingState<Unit>;
              return SldsButton(
                onPressed: loading
                    ? null
                    : () async => context.read<AuthCubit>().logout(),
                state: loading
                    ? SldsComponentState.loading
                    : SldsComponentState.defaultState,
                child: Text(l10(context).logout),
              );
            },
          ),
        ],
      ),
    ),
  );
}
