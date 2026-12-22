import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/core/config/env.dart';
import 'package:keystone_flutter/core/extensions/build_context_x.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/auth/cubit/social_sign_in_cubit.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/presentation/extensions/auth_failure_x.dart';
import 'package:keystone_flutter/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// "Continue with Apple" (and later Google). Shows nothing when no provider
/// is enabled for this platform, so it's safe to drop into any auth screen.
class SocialSignInButtons extends StatelessWidget {
  const new({super.key});

  /// Native Sign in with Apple is iOS-only here; Android and web would need
  /// Apple's web flow.
  static bool get _appleAvailable =>
      Env.appleSignInEnabled &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Widget build(BuildContext context) {
    if (!_appleAvailable) return const SizedBox.shrink();

    return BlocProvider(
      create: (context) => SocialSignInCubit(context.read<AuthRepository>()),
      child: const _SocialSignInView(),
    );
  }
}

class _SocialSignInView extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isSubmitting = context.select<SocialSignInCubit, bool>(
      (cubit) => cubit.state.status.isSubmitting,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocListener<SocialSignInCubit, SocialSignInState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == FormStatus.failure,
      listener: (context, state) => context.showSnackBar(
        state.failure?.localizedMessage(l10n) ?? l10n.errorUnexpected,
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: SignInWithAppleButton(
          text: l10n.loginWithApple,
          // Apple's guidelines: white button on dark backgrounds.
          style: isDark
              ? SignInWithAppleButtonStyle.white
              : SignInWithAppleButtonStyle.black,
          onPressed: isSubmitting
              ? null
              : () => context.read<SocialSignInCubit>().signInWithApple(),
        ),
      ),
    );
  }
}
