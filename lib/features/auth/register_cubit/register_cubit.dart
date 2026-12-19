import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';

part 'register_state.dart';

class RegisterCubit extends Cubit<RegisterState> {
  new(this._authRepository) : super(const RegisterState());

  final AuthRepository _authRepository;

  Future<void> submit({required String email, required String password}) async {
    if (state.status.isSubmitting) return;
    emit(const RegisterState(status: FormStatus.submitting));

    try {
      final result = await _authRepository.signUpWithEmail(
        email: email.trim(),
        password: password,
      );
      if (isClosed) return;
      emit(
        RegisterState(
          status: FormStatus.success,
          emailConfirmationRequired:
              result == SignUpResult.emailConfirmationRequired,
        ),
      );
    } on AuthFailure catch (e) {
      if (!isClosed) {
        emit(
          RegisterState(status: FormStatus.failure, errorMessage: e.message),
        );
      }
    }
  }
}
