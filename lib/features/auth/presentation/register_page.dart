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
import 'package:keystone_flutter/features/auth/presentation/extensions/auth_failure_x.dart';
import 'package:keystone_flutter/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:keystone_flutter/l10n/l10n.dart';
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
    final l10n = context.l10n;
    final isSubmitting = context.select<RegisterCubit, bool>(
      (cubit) => cubit.state.status.isSubmitting,
    );

    return BlocListener<RegisterCubit, RegisterState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == FormStatus.failure) {
          context.showSnackBar(
            state.failure?.localizedMessage(l10n) ?? l10n.registerFailed,
          );
        } else if (state.status == FormStatus.success &&
            state.emailConfirmationRequired) {
          context
            ..showSnackBar(l10n.registerCheckEmail)
            ..go(AppRoutes.login);
        }
        // Success with a session: the router redirects to /home.
      },
      child: AuthFormLayout(
        title: l10n.registerTitle,
        formKey: _formKey,
        children: [
          EmailField(controller: _emailController),
          const SizedBox(height: 16),
          PasswordField(
            controller: _passwordController,
            validator: Validators.newPassword(l10n),
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
          ),
          const SizedBox(height: 16),
          PasswordField(
            controller: _confirmController,
            label: l10n.registerConfirmPasswordLabel,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onFieldSubmitted: (_) => _submit(),
            validator: Validators.matches(l10n, () => _passwordController.text),
          ),
          const SizedBox(height: 24),
          LoadingButton(
            label: l10n.registerSubmit,
            isLoading: isSubmitting,
            onPressed: _submit,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.go(AppRoutes.login),
            child: Text(l10n.registerHaveAccount),
          ),
        ],
      ),
    );
  }
}
