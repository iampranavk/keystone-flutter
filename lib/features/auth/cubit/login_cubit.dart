import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';

part 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  new(this._authRepository) : super(const LoginState());

  final AuthRepository _authRepository;

  Future<void> submit({required String email, required String password}) async {
    if (state.status.isSubmitting) return;
    emit(const LoginState(status: FormStatus.submitting));

    try {
      await _authRepository.signInWithEmail(
        email: email.trim(),
        password: password,
      );
      // AuthBloc picks up the session; the router redirects to /home,
      // which can close this cubit, hence the isClosed checks.
      if (!isClosed) emit(const LoginState(status: FormStatus.success));
    } on AuthFailure catch (e) {
      if (!isClosed) {
        emit(LoginState(status: FormStatus.failure, errorMessage: e.message));
      }
    }
  }
}
