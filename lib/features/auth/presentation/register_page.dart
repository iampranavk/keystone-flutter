import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:keystone_flutter/app/router/app_routes.dart';
import 'package:keystone_flutter/core/extensions/build_context_x.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/core/utils/validators.dart';
import 'package:keystone_flutter/core/widgets/email_field.dart';
import 'package:keystone_flutter/core/widgets/loading_button.dart';
import 'package:keystone_flutter/core/widgets/password_field.dart';
import 'package:keystone_flutter/features/auth/cubit/register_cubit.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:material_ui/material_ui.dart';

class RegisterPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => RegisterCubit(context.read<AuthRepository>()),
      child: const _RegisterView(),
    );
  }
}

class _RegisterView extends StatefulWidget {
  const new();

  @override
  State<_RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<_RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await context.read<RegisterCubit>().submit(
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = context.select<RegisterCubit, bool>(
      (cubit) => cubit.state.status.isSubmitting,
    );

    return BlocListener<RegisterCubit, RegisterState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == FormStatus.failure) {
          context.showSnackBar(state.errorMessage ?? 'Sign up failed');
        } else if (state.status == FormStatus.success &&
            state.emailConfirmationRequired) {
          context
            ..showSnackBar('Check your email to confirm your account.')
            ..go(AppRoutes.login);
        }
        // Success with a session: the router redirects to /home.
      },
      child: AuthFormLayout(
        title: 'Create account',
        formKey: _formKey,
        children: [
          EmailField(controller: _emailController),
          const SizedBox(height: 16),
          PasswordField(
            controller: _passwordController,
            validator: Validators.newPassword,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
          ),
          const SizedBox(height: 16),
          PasswordField(
            controller: _confirmController,
            label: 'Confirm password',
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onFieldSubmitted: (_) => _submit(),
            validator: (value) => value == _passwordController.text
                ? null
                : 'Passwords do not match',
          ),
          const SizedBox(height: 24),
          LoadingButton(
            label: 'Sign up',
            isLoading: isSubmitting,
            onPressed: _submit,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.go(AppRoutes.login),
            child: const Text('Already have an account? Log in'),
          ),
        ],
      ),
    );
  }
}
