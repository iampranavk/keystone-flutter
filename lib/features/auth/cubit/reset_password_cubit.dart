import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';

part 'reset_password_state.dart';

class ResetPasswordCubit extends Cubit<ResetPasswordState> {
  new(this._authRepository) : super(const ResetPasswordState());

  final AuthRepository _authRepository;

  Future<void> submit({required String password}) async {
    if (state.status.isSubmitting) return;
    emit(const ResetPasswordState(status: FormStatus.submitting));

    try {
      await _authRepository.updatePassword(password);
      if (!isClosed) {
        emit(const ResetPasswordState(status: FormStatus.success));
      }
    } on AuthFailure catch (e) {
      if (!isClosed) {
        emit(
          ResetPasswordState(
            status: FormStatus.failure,
            errorMessage: e.message,
          ),
        );
      }
    }
  }
}
