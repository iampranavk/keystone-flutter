import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:keystone_flutter/app/router/app_routes.dart';
import 'package:keystone_flutter/core/extensions/build_context_x.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/core/utils/validators.dart';
import 'package:keystone_flutter/core/widgets/email_field.dart';
import 'package:keystone_flutter/core/widgets/loading_button.dart';
import 'package:keystone_flutter/core/widgets/password_field.dart';
import 'package:keystone_flutter/features/auth/cubit/login_cubit.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/presentation/extensions/auth_failure_x.dart';
import 'package:keystone_flutter/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:keystone_flutter/features/auth/presentation/widgets/social_sign_in_buttons.dart';
import 'package:keystone_flutter/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

class LoginPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LoginCubit(context.read<AuthRepository>()),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatefulWidget {
  const new();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await context.read<LoginCubit>().submit(
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isSubmitting = context.select<LoginCubit, bool>(
      (cubit) => cubit.state.status.isSubmitting,
    );

    return BlocListener<LoginCubit, LoginState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == FormStatus.failure,
      listener: (context, state) => context.showSnackBar(
        state.failure?.localizedMessage(l10n) ?? l10n.loginFailed,
      ),
      child: AuthFormLayout(
        title: l10n.loginTitle,
        formKey: _formKey,
        children: [
          EmailField(controller: _emailController),
          const SizedBox(height: 16),
          PasswordField(
            controller: _passwordController,
            validator: Validators.notEmpty(l10n),
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.go(AppRoutes.forgotPassword),
              child: Text(l10n.loginForgotPassword),
            ),
          ),
          const SizedBox(height: 16),
          LoadingButton(
            label: l10n.loginSubmit,
            isLoading: isSubmitting,
            onPressed: _submit,
          ),
          const SizedBox(height: 16),
          _OrDivider(label: l10n.loginOr),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => context.go(AppRoutes.magicLink),
            child: Text(l10n.loginWithMagicLink),
          ),
          const SocialSignInButtons(),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.go(AppRoutes.register),
            child: Text(l10n.loginNoAccount),
          ),
        ],
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const new({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}
