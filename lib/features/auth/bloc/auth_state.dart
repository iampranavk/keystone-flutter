part of 'auth_bloc.dart';

enum AuthStatus { unknown, authenticated, unauthenticated, passwordRecovery }

final class AuthState extends Equatable {
  const new _({this.status = AuthStatus.unknown, this.user, this.linkError});

  const new unknown() : this._();

  const new authenticated(AppUser user)
    : this._(status: AuthStatus.authenticated, user: user);

  const new unauthenticated() : this._(status: AuthStatus.unauthenticated);

  /// Signed in through a reset link; must set a new password before
  /// using the app.
  const new passwordRecovery(AppUser user)
    : this._(status: AuthStatus.passwordRecovery, user: user);

  final AuthStatus status;
  final AppUser? user;

  /// Set briefly when an auth link could not be used, so the app can tell
  /// the user once. Cleared right after.
  final AuthFailure? linkError;

  AuthState withLinkError(AuthFailure? error) =>
      AuthState._(status: status, user: user, linkError: error);

  @override
  List<Object?> get props => [status, user, linkError];
}
