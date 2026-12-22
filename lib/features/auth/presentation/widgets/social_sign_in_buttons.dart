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

/// "Continue with Apple" and "Continue with Google". Shows only the
/// providers that are set up for this platform, and nothing at all when
/// none are, so it's safe to drop into any auth screen.
class SocialSignInButtons extends StatelessWidget {
  const new({super.key});

  static bool get _isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Native Sign in with Apple is iOS-only here; Android and web would need
  /// Apple's web flow.
  static bool get _appleAvailable => Env.appleSignInEnabled && _isIOS;

  /// Android needs only the Web client ID; iOS also needs its own client ID.
  static bool get _googleAvailable =>
      Env.googleWebClientId.isNotEmpty &&
      (_isAndroid || (_isIOS && Env.googleIosClientId.isNotEmpty));

  @override
  Widget build(BuildContext context) {
    if (!_appleAvailable && !_googleAvailable) return const SizedBox.shrink();

    return BlocProvider(
      create: (context) => SocialSignInCubit(context.read<AuthRepository>()),
      child: _SocialSignInView(
        showApple: _appleAvailable,
        showGoogle: _googleAvailable,
      ),
    );
  }
}

class _SocialSignInView extends StatelessWidget {
  const new({required this.showApple, required this.showGoogle});

  final bool showApple;
  final bool showGoogle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isSubmitting = context.select<SocialSignInCubit, bool>(
      (cubit) => cubit.state.status.isSubmitting,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cubit = context.read<SocialSignInCubit>();

    return BlocListener<SocialSignInCubit, SocialSignInState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == FormStatus.failure,
      listener: (context, state) => context.showSnackBar(
        state.failure?.localizedMessage(l10n) ?? l10n.errorUnexpected,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showApple)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SignInWithAppleButton(
                text: l10n.loginWithApple,
                // Apple's guidelines: white button on dark backgrounds.
                style: isDark
                    ? SignInWithAppleButtonStyle.white
                    : SignInWithAppleButtonStyle.black,
                onPressed: isSubmitting ? null : cubit.signInWithApple,
              ),
            ),
          if (showGoogle)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: _GoogleButton(
                label: l10n.loginWithGoogle,
                onPressed: isSubmitting ? null : cubit.signInWithGoogle,
              ),
            ),
        ],
      ),
    );
  }
}

/// Google's "Neutral" button style (branding guidelines): #F2F2F2 fill,
/// #1F1F1F text, no border. The logo asset carries the same #F2F2F2 tile,
/// so only the "G" shows.
class _GoogleButton extends StatelessWidget {
  const new({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  static const _fill = Color(0xFFF2F2F2);
  static const _text = Color(0xFF1F1F1F);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Image.asset(
          'assets/images/google_logo.png',
          height: 18,
          opacity: AlwaysStoppedAnimation(onPressed == null ? 0.6 : 1),
        ),
        label: Text(label),
        style: FilledButton.styleFrom(
          backgroundColor: _fill,
          foregroundColor: _text,
          disabledBackgroundColor: _fill.withValues(alpha: 0.6),
          disabledForegroundColor: _text.withValues(alpha: 0.6),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }
}
