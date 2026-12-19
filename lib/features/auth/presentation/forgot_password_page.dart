import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:keystone_flutter/app/router/app_routes.dart';
import 'package:keystone_flutter/core/extensions/build_context_x.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/core/widgets/email_field.dart';
import 'package:keystone_flutter/core/widgets/loading_button.dart';
import 'package:keystone_flutter/features/auth/cubit/forgot_password_cubit.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:material_ui/material_ui.dart';

class ForgotPasswordPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ForgotPasswordCubit(context.read<AuthRepository>()),
      child: const _ForgotPasswordView(),
    );
  }
}

class _ForgotPasswordView extends StatefulWidget {
  const new();

  @override
  State<_ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<_ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await context.read<ForgotPasswordCubit>().submit(
      email: _emailController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = context.select<ForgotPasswordCubit, FormStatus>(
      (cubit) => cubit.state.status,
    );

    return BlocListener<ForgotPasswordCubit, ForgotPasswordState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == FormStatus.failure,
      listener: (context, state) => context.showSnackBar(
        state.errorMessage ?? 'Could not send the reset link',
      ),
      child: status == FormStatus.success
          ? AuthFormLayout(
              title: 'Check your email',
              // Deliberately vague: never reveal whether an account exists.
              subtitle:
                  'If an account exists for ${_emailController.text.trim()}, '
                  'you will receive a link to reset your password.',
              formKey: _formKey,
              children: [
                FilledButton(
                  onPressed: () => context.go(AppRoutes.login),
                  child: const Text('Back to log in'),
                ),
              ],
            )
          : AuthFormLayout(
              title: 'Forgot password?',
              subtitle: "Enter your email and we'll send you a reset link.",
              formKey: _formKey,
              children: [
                EmailField(
                  controller: _emailController,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 24),
                LoadingButton(
                  label: 'Send reset link',
                  isLoading: status.isSubmitting,
                  onPressed: _submit,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => context.go(AppRoutes.login),
                  child: const Text('Back to log in'),
                ),
              ],
            ),
    );
  }
}
