import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/core/extensions/build_context_x.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/core/utils/validators.dart';
import 'package:keystone_flutter/core/widgets/loading_button.dart';
import 'package:keystone_flutter/core/widgets/password_field.dart';
import 'package:keystone_flutter/features/auth/bloc/auth_bloc.dart';
import 'package:keystone_flutter/features/auth/cubit/reset_password_cubit.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/presentation/extensions/auth_failure_x.dart';
import 'package:keystone_flutter/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:keystone_flutter/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Shown after the user opens a password-reset link. The router keeps them
/// here until they set a new password or cancel (which signs them out).
class ResetPasswordPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ResetPasswordCubit(context.read<AuthRepository>()),
      child: const _ResetPasswordView(),
    );
  }
}

class _ResetPasswordView extends StatefulWidget {
  const new();

  @override
  State<_ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<_ResetPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await context.read<ResetPasswordCubit>().submit(
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isSubmitting = context.select<ResetPasswordCubit, bool>(
      (cubit) => cubit.state.status.isSubmitting,
    );

    return BlocListener<ResetPasswordCubit, ResetPasswordState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == FormStatus.failure) {
          context.showSnackBar(
            state.failure?.localizedMessage(l10n) ?? l10n.resetPasswordFailed,
          );
        } else if (state.status == FormStatus.success) {
          context.showSnackBar(l10n.resetPasswordSuccess);
          // Leaves recovery mode; the router then moves to /home.
          context.read<AuthBloc>().add(const AuthPasswordRecoveryCompleted());
        }
      },
      child: AuthFormLayout(
        title: l10n.resetPasswordTitle,
        subtitle: l10n.resetPasswordSubtitle,
        formKey: _formKey,
        children: [
          PasswordField(
            controller: _passwordController,
            label: l10n.resetPasswordNewLabel,
            validator: Validators.newPassword(l10n),
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
          ),
          const SizedBox(height: 16),
          PasswordField(
            controller: _confirmController,
            label: l10n.resetPasswordConfirmLabel,
            validator: Validators.matches(l10n, () => _passwordController.text),
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 24),
          LoadingButton(
            label: l10n.resetPasswordSubmit,
            isLoading: isSubmitting,
            onPressed: _submit,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () =>
                context.read<AuthBloc>().add(const AuthSignOutRequested()),
            child: Text(l10n.commonCancel),
          ),
        ],
      ),
    );
  }
}
