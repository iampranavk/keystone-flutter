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
