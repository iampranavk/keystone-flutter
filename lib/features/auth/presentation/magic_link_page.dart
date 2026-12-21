import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:keystone_flutter/app/router/app_routes.dart';
import 'package:keystone_flutter/core/extensions/build_context_x.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/core/widgets/email_field.dart';
import 'package:keystone_flutter/core/widgets/loading_button.dart';
import 'package:keystone_flutter/features/auth/cubit/magic_link_cubit.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/presentation/extensions/auth_failure_x.dart';
import 'package:keystone_flutter/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:keystone_flutter/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Passwordless sign-in: emails a one-time link. Opening it signs the user
/// in, and the router moves them to /home like any other sign-in.
class MagicLinkPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => MagicLinkCubit(context.read<AuthRepository>()),
      child: const _MagicLinkView(),
    );
  }
}

class _MagicLinkView extends StatefulWidget {
  const new();

  @override
  State<_MagicLinkView> createState() => _MagicLinkViewState();
}

class _MagicLinkViewState extends State<_MagicLinkView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await context.read<MagicLinkCubit>().submit(email: _emailController.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select<MagicLinkCubit, FormStatus>(
      (cubit) => cubit.state.status,
    );

    return BlocListener<MagicLinkCubit, MagicLinkState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == FormStatus.failure,
      listener: (context, state) => context.showSnackBar(
        state.failure?.localizedMessage(l10n) ?? l10n.magicLinkFailed,
      ),
      child: status == FormStatus.success
          ? AuthFormLayout(
              title: l10n.magicLinkSentTitle,
              subtitle: l10n.magicLinkSentMessage(_emailController.text.trim()),
              formKey: _formKey,
              children: [
                FilledButton(
                  onPressed: () => context.go(AppRoutes.login),
                  child: Text(l10n.commonBackToLogin),
                ),
              ],
            )
          : AuthFormLayout(
              title: l10n.magicLinkTitle,
              subtitle: l10n.magicLinkSubtitle,
              formKey: _formKey,
              children: [
                EmailField(
                  controller: _emailController,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 24),
                LoadingButton(
                  label: l10n.magicLinkSubmit,
                  isLoading: status.isSubmitting,
                  onPressed: _submit,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => context.go(AppRoutes.login),
                  child: Text(l10n.commonBackToLogin),
                ),
              ],
            ),
    );
  }
}
