import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';

part 'social_sign_in_state.dart';

/// Sign in with Apple (and later Google). On success the AuthBloc picks up
/// the new session and the router moves to /home.
class SocialSignInCubit extends Cubit<SocialSignInState> {
  new(this._authRepository) : super(const SocialSignInState());

  final AuthRepository _authRepository;

  Future<void> signInWithApple() => _signIn(_authRepository.signInWithApple);
  Future<void> signInWithGoogle() => _signIn(_authRepository.signInWithGoogle);

  Future<void> _signIn(Future<void> Function() signIn) async {
    if (state.status.isSubmitting) return;
    emit(const SocialSignInState(status: FormStatus.submitting));

    try {
      await signIn();
      if (!isClosed) emit(const SocialSignInState(status: FormStatus.success));
    } on AuthFailure catch (e) {
      if (isClosed) return;
      // Closing the sheet isn't an error: just go back to idle.
      emit(
        e.type == AuthFailureType.cancelled
            ? const SocialSignInState()
            : SocialSignInState(status: FormStatus.failure, failure: e),
      );
    }
  }
}
