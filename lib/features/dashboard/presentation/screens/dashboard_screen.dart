import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_template/core/utils/app_imports.dart';
import 'package:flutter_template/core/widgets/app_exit_alert.dart';
import 'package:flutter_template/features/dashboard/presentation/dashboard_constants.dart';
import 'package:flutter_template/features/dashboard/presentation/bloc/bottom_nav_cubit/bottom_nav_cubit.dart';
import 'package:flutter_template/features/dashboard/presentation/widgets/bottom_nav_widget.dart';
import 'package:flutter_template/features/profile/profile.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ProfileBloc>().add(const GetProfileEvent());
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BottomNavCubit, List<String>>(
      builder: (context, history) {
        final screens = DashboardConstants().screenMap;
        final index = screens.keys.toList().indexOf(history.last);
        return AppExitAlert(
          isToDisplayExitMessage: history.last == BottomNavString.home,
          optionalWillPopFunction: context.read<BottomNavCubit>().goBack,
          child: Scaffold(
            bottomNavigationBar: BottomNavWidget(
              currentIndex: index,
              onTabSelected: (index) => context
                  .read<BottomNavCubit>()
                  .updateScreen(screens.keys.elementAt(index)),
            ),
            body: IndexedStack(index: index, children: screens.values.toList()),
          ),
        );
      },
    );
  }
}
