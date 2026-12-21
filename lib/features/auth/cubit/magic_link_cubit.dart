import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';

part 'magic_link_state.dart';

class MagicLinkCubit extends Cubit<MagicLinkState> {
  new(this._authRepository) : super(const MagicLinkState());

  final AuthRepository _authRepository;

  Future<void> submit({required String email}) async {
    if (state.status.isSubmitting) return;
    emit(const MagicLinkState(status: FormStatus.submitting));

    try {
      await _authRepository.sendMagicLink(email.trim());
      if (!isClosed) emit(const MagicLinkState(status: FormStatus.success));
    } on AuthFailure catch (e) {
      if (!isClosed) {
        emit(MagicLinkState(status: FormStatus.failure, failure: e));
      }
    }
  }
}
