import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_template/core/utils/app_imports.dart';
import 'package:flutter_template/core/cubits/theme_cubit/theme_cubit.dart';
import 'package:flutter_template/core/utils/localization/localization_service.dart';

class ThemeWidget extends StatelessWidget {
  const ThemeWidget({super.key});
  @override
  Widget build(BuildContext context) => BlocBuilder<ThemeCubit, ThemeMode>(
    builder: (context, mode) => SwitchListTile(
      title: SldsText(l10(context).dark_mode),
      value: mode == ThemeMode.dark,
      onChanged: (value) async => context.read<ThemeCubit>().changeTheme(
        value ? ThemeMode.dark : ThemeMode.light,
      ),
    ),
  );
}
