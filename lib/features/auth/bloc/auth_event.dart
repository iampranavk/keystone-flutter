part of 'auth_bloc.dart';

sealed class AuthEvent {
  const new();
}

final class AuthSubscriptionRequested extends AuthEvent {
  const new();
}

final class AuthSignOutRequested extends AuthEvent {
  const new();
}

/// Added once the user has set a new password after a reset link.
final class AuthPasswordRecoveryCompleted extends AuthEvent {
  const new();
}
