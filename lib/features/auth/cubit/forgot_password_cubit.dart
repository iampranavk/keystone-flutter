import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';

part 'forgot_password_state.dart';

class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  new(this._authRepository) : super(const ForgotPasswordState());

  final AuthRepository _authRepository;

  Future<void> submit({required String email}) async {
    if (state.status.isSubmitting) return;
    emit(const ForgotPasswordState(status: FormStatus.submitting));

    try {
      await _authRepository.sendPasswordResetEmail(email.trim());
      if (!isClosed) {
        emit(const ForgotPasswordState(status: FormStatus.success));
      }
    } on AuthFailure catch (e) {
      if (!isClosed) {
        emit(
          ForgotPasswordState(
            status: FormStatus.failure,
            errorMessage: e.message,
          ),
        );
      }
    }
  }
}
