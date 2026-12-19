import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/app_user.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  new({required this._authRepository}) : super(const AuthState.unknown()) {
    on<AuthSubscriptionRequested>(_onSubscriptionRequested);
    on<AuthSignOutRequested>(_onSignOutRequested);
    on<AuthPasswordRecoveryCompleted>(_onPasswordRecoveryCompleted);
  }

  final AuthRepository _authRepository;

  Future<void> _onSubscriptionRequested(
    AuthSubscriptionRequested event,
    Emitter<AuthState> emit,
  ) {
    return Future.wait([
      emit.onEach(
        _authRepository.user,
        onData: (user) {
          if (user == null) {
            emit(const AuthState.unauthenticated());
          } else if (state.status == AuthStatus.passwordRecovery) {
            // Stay in recovery (e.g. through token refreshes) until the
            // new password is set.
            emit(AuthState.passwordRecovery(user));
          } else {
            emit(AuthState.authenticated(user));
          }
        },
        onError: addError,
      ),
      emit.onEach(
        _authRepository.passwordRecovery,
        onData: (user) => emit(AuthState.passwordRecovery(user)),
        onError: addError,
      ),
      emit.onEach(
        _authRepository.linkErrors,
        onData: (failure) {
          // One-shot: surface it, then clear so a repeat error shows again.
          emit(state.withLinkError(failure));
          emit(state.withLinkError(null));
        },
        onError: addError,
      ),
    ]);
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      // The user stream emits null, so the state updates on its own.
      await _authRepository.signOut();
    } on AuthFailure catch (e, s) {
      addError(e, s);
    }
  }

  void _onPasswordRecoveryCompleted(
    AuthPasswordRecoveryCompleted event,
    Emitter<AuthState> emit,
  ) {
    final user = state.user;
    if (state.status == AuthStatus.passwordRecovery && user != null) {
      emit(AuthState.authenticated(user));
    }
  }
}
