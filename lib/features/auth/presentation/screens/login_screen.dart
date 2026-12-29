import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_template/core/services/state/normal_state.dart';
import 'package:flutter_template/core/utils/app_imports.dart';
import 'package:flutter_template/core/utils/localization/localization_service.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/features/auth/presentation/bloc/login_bloc/login_bloc.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    context.read<LoginBloc>().add(const ResetLoginEvent());
  }

  void _login() {
    if (_form.currentState?.validate() ?? false) {
      context.read<LoginBloc>().add(
        LoginUserEvent(username: _username.text, password: _password.text),
      );
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _password.clear();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ScreenPadding(
        child: SingleChildScrollView(
          child: AutofillGroup(
            child: Form(
              key: _form,
              child: Column(
                children: [
                  SldsText(
                    l10(context).login,
                    variant: SldsTextVariant.heading2,
                  ),
                  50.verticalSpace,
                  SldsInput(
                    controller: _username,
                    label: l10(context).username,
                    textCapitalization: TextCapitalization.none,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: const [AutofillHints.username],
                    maxLength: 256,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? l10(context).required_field
                        : null,
                  ),
                  20.verticalSpace,
                  SldsInput(
                    controller: _password,
                    label: l10(context).password,
                    obscureText: true,
                    textCapitalization: TextCapitalization.none,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: const [AutofillHints.password],
                    maxLength: 1024,
                    validator: (value) => value == null || value.isEmpty
                        ? l10(context).required_field
                        : null,
                  ),
                  20.verticalSpace,
                  BlocBuilder<LoginBloc, LoginState>(
                    builder: (context, state) {
                      final loading =
                          state.loginState is NormalLoadingState<bool>;
                      final failure = state.loginState.failure;
                      return Column(
                        children: [
                          if (failure != null) ...[
                            SldsText(
                              failureText(context, failure.code),
                              color: context.slds.colors.error,
                            ),
                            12.verticalSpace,
                          ],
                          SldsButton(
                            onPressed: loading ? null : _login,
                            state: loading
                                ? SldsComponentState.loading
                                : SldsComponentState.defaultState,
                            child: Text(l10(context).login),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

String failureText(BuildContext context, FailureCode code) => switch (code) {
  FailureCode.invalidCredentials => l10(context).invalid_credentials,
  FailureCode.offline => l10(context).offline_error,
  FailureCode.deviceNotSecure => l10(context).sign_in_device_not_secure,
  FailureCode.timeout => l10(context).timeout_error,
  _ => l10(context).generic_error,
};
